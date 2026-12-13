import 'package:emart/consts/consts.dart';

/// A label and its value, twice, side by side.
///
/// Both columns share the row instead of one holding a fixed 130px box: a
/// value such as "Cash on Delivery" or a long product name overflowed that box
/// and painted the yellow-and-black overflow stripes in Arabic. Text now wraps
/// inside its half.
Widget orderPlaceDetails({title1, title2, d1, d2}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              "$title1".text.fontFamily(semibold).make(),
              "$d1".text.color(redColor).fontFamily(semibold).make(),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              "$title2".text.fontFamily(semibold).make(),
              "$d2".text.make(),
            ],
          ),
        ),
      ],
    ),
  );
}
