import 'package:emart/consts/consts.dart';

/// One short sentence under the fields, in the app's error colour with a small
/// icon. It draws nothing at all when there is no error, so a screen never
/// shows an empty box. The row follows the reading direction: icon first, then
/// the sentence, so it reads correctly in Arabic and in English.
class AuthErrorBanner extends StatelessWidget {
  final String? message;

  const AuthErrorBanner({Key? key, this.message}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final String text = (message ?? '').trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: redColor.withOpacity(0.08),
        border: Border.all(color: redColor.withOpacity(0.45)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: redColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              textAlign: TextAlign.start,
              style: const TextStyle(
                  color: redColor, fontFamily: semibold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
