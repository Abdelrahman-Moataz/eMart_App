import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/auth_errors.dart';
import 'package:emart/widgets_common/auth_error_banner.dart';

/// The "Forgot password" sheet.
///
/// It asks for the address, hands it to [sender], and answers the same way
/// whether or not that address has an account: the person is told a link is on
/// its way, so this screen cannot be used to find out which emails exist. A
/// request that genuinely failed stays on the sheet as one sentence, in the
/// same banner the login screen uses.
///
/// [sender] returns null when the link was sent (or when the address has no
/// account, which is answered the same way), or the sentence to show when the
/// request failed. Keeping the network call behind that callback is what lets
/// the sheet be drawn and tested without Firebase.
Future<bool> showPasswordResetDialog(
  BuildContext context, {
  required Future<String?> Function(String email) sender,
  String initialEmail = '',
}) async {
  final bool? sent = await showDialog<bool>(
    context: context,
    builder: (_) => PasswordResetDialog(
      sender: sender,
      initialEmail: initialEmail,
    ),
  );
  if (sent == true && context.mounted) {
    VxToast.show(context, msg: AuthMessages.resetSent());
  }
  return sent == true;
}

class PasswordResetDialog extends StatefulWidget {
  final Future<String?> Function(String email) sender;
  final String initialEmail;

  const PasswordResetDialog({
    Key? key,
    required this.sender,
    this.initialEmail = '',
  }) : super(key: key);

  @override
  State<PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<PasswordResetDialog> {
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail.trim());
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final String? failure = await widget.sender(_email.text);
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _sending = false;
      _error = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(AuthMessages.resetTitle()),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AuthMessages.resetBody()),
            const SizedBox(height: 12),
            TextField(
              key: const Key('reset-email-field'),
              controller: _email,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                labelText: tr('Email'),
                border: const OutlineInputBorder(),
              ),
            ),
            AuthErrorBanner(message: _error),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('reset-cancel'),
          onPressed: _sending ? null : () => Navigator.of(context).pop(false),
          child: Text(AuthMessages.resetCancel()),
        ),
        TextButton(
          key: const Key('reset-send'),
          onPressed: _sending ? null : _send,
          child: _sending
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(AuthMessages.resetSend()),
        ),
      ],
    );
  }
}
