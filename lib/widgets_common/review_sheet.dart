import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/widgets_common/auth_error_banner.dart';

/// The sheet where a shopper rates a product and, if they want, says why.
///
/// [save] does the write, so the sheet can be drawn and tested without
/// Firebase: it gets the rating and the comment, and returns null when it
/// saved or one sentence to show when it did not.
Future<bool> showReviewSheet(
  BuildContext context, {
  required Future<String?> Function(int rating, String comment) save,
  int initialRating = 0,
  String initialComment = '',
}) async {
  final bool? saved = await showDialog<bool>(
    context: context,
    builder: (_) => ReviewSheet(
      save: save,
      initialRating: initialRating,
      initialComment: initialComment,
    ),
  );
  if (saved == true && context.mounted) {
    VxToast.show(context, msg: tr('Thanks for rating'));
  }
  return saved == true;
}

class ReviewSheet extends StatefulWidget {
  final Future<String?> Function(int rating, String comment) save;
  final int initialRating;
  final String initialComment;

  const ReviewSheet({
    Key? key,
    required this.save,
    this.initialRating = 0,
    this.initialComment = '',
  }) : super(key: key);

  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<ReviewSheet> {
  late int _rating = widget.initialRating.clamp(0, 5);
  late final TextEditingController _comment =
      TextEditingController(text: widget.initialComment);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (_rating < 1) {
      setState(() => _error = tr('Pick a rating from one to five stars'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final String? failure = await widget.save(_rating, _comment.text);
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _saving = false;
      _error = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr(widget.initialRating > 0 ? 'Your rating' : 'Rate this product')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: List<Widget>.generate(5, (int index) {
                final int star = index + 1;
                return IconButton(
                  key: Key('review-star-$star'),
                  tooltip: '$star',
                  iconSize: 34,
                  onPressed: _saving ? null : () => setState(() => _rating = star),
                  icon: Icon(
                    star <= _rating ? Icons.star : Icons.star_border,
                    color: golden,
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('review-comment'),
              controller: _comment,
              maxLength: 500,
              maxLines: 4,
              minLines: 2,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                labelText: tr('Write a comment (optional)'),
                border: const OutlineInputBorder(),
              ),
            ),
            AuthErrorBanner(message: _error),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('review-cancel'),
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(tr('Cancel')),
        ),
        TextButton(
          key: const Key('review-send'),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(tr('Publish review')),
        ),
      ],
    );
  }
}
