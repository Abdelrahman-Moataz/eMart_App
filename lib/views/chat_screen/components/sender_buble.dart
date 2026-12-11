import 'package:emart/consts/consts.dart';
import 'package:intl/intl.dart' as intl;

/// One message in a conversation.
///
/// [senderName] is shown above the text; which side the bubble sits on is the
/// caller's decision, because only the caller knows who sent it.
Widget senderBubble(dynamic data,
    {String senderName = '', bool isMine = false}) {
  var t = data['created_on'] == null
      ? DateTime.now()
      : data['created_on'].toDate();

  var time = intl.DateFormat("h:mm a").format(t);

  final bool mine = isMine;

  return Directionality(
    textDirection: mine ? TextDirection.rtl : TextDirection.ltr,
    child: Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        color: mine ? redColor : darkFontGrey,
        borderRadius: mine
            ? const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
              )
            : const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          //todo check this one after making the seller app
          senderName.text.color(whiteColor.withOpacity(0.5)).make(),
          "${data['msg']}".text.white.size(16).make(),
          5.heightBox,
          time.text.color(whiteColor.withOpacity(0.5)).make(),
        ],
      ),
    ),
  );
}
