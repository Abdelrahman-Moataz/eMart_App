import 'package:emart/consts/consts.dart';

/// One stage of an order, with a tick when it has happened.
///
/// The label sits in the tile's own title slot rather than inside a fixed
/// 120px box: "تم التوصيل" is wider than that box, and the row it sat in
/// overflowed by 30 to 45 pixels in Arabic.
Widget orderStatus({icon, color, title, showDone}) {
  return ListTile(
    leading: Icon(
      icon,
      color: color,
    ).box.border(color: redColor).make(),
    title: "$title".text.color(darkFontGrey).make(),
    trailing: showDone == true
        ? Icon(
            Icons.done,
            color: color,
          )
              .box
              .border(color: color)
              .roundedSM
              .padding(const EdgeInsets.all(4))
              .make()
        : null,
  );
}
