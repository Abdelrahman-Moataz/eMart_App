import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';

/// How far a field scrolls itself clear of the keyboard when it takes focus.
///
/// Every form uses this, so a field near the bottom of a long form is never
/// left behind the keyboard.
EdgeInsets keyboardScrollPadding(BuildContext context) =>
    EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 20);

Widget customTextField({ String? title, String? hint, controller, isPass }){
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [

      title!.text.color(redColor).fontFamily(semibold).size(16).make(),
      5.heightBox,
      _FieldBody(hint: hint, controller: controller, isPass: isPass == true),
      5.heightBox
    ],
  );
}

/// A password field gets an eye control inside it: tapping it shows the text,
/// tapping again hides it. The control is the field's suffix, so it sits on the
/// trailing side of the field in both Arabic and English, and it keeps a full
/// 48x48 touch target.
class _FieldBody extends StatefulWidget {
  final String? hint;
  final dynamic controller;
  final bool isPass;

  const _FieldBody({Key? key, this.hint, this.controller, this.isPass = false})
      : super(key: key);

  @override
  State<_FieldBody> createState() => _FieldBodyState();
}

class _FieldBodyState extends State<_FieldBody> {
  late bool _hidden = widget.isPass;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      obscureText: widget.isPass && _hidden,
      controller: widget.controller,
      scrollPadding: keyboardScrollPadding(context),
      decoration: InputDecoration(
        hintStyle: const TextStyle(
          fontFamily: semibold,
          color: textfieldGrey,
        ),
        hintText: widget.hint,
        isDense: true,
        fillColor: lightGrey,
        filled: true,
        border: InputBorder.none,
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: redColor),
        ),
        suffixIcon: widget.isPass
            ? IconButton(
                key: const Key('password-visibility-toggle'),
                tooltip:
                    _hidden ? tr('Show password') : tr('Hide password'),
                iconSize: 22,
                constraints:
                    const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  _hidden ? Icons.visibility_off : Icons.visibility,
                  color: textfieldGrey,
                ),
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : null,
      ),
    );
  }
}
