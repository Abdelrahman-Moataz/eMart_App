import 'package:emart/consts/consts.dart';

Widget ourButton({
  required Function() onPress,
  required Color color,
  required Color textColor,
  required String? title,
  bool enabled = true,
}) {
  return ElevatedButton(
    style: ElevatedButton.styleFrom(
      backgroundColor: color,
      disabledBackgroundColor: textfieldGrey,
      padding: const EdgeInsets.all(12),
    ),
    onPressed: enabled ? onPress : null,
    child: title
        ?.text
        .color(enabled ? textColor : darkFontGrey)
        .fontFamily(bold)
        .make(),
  );
}
