import 'package:emart/consts/consts.dart';
import 'package:emart/services/dates.dart';
import 'package:emart/services/doc.dart';

/// One message in a conversation.
///
/// [senderName] is shown above the text; which side the bubble sits on is the
/// caller's decision, because only the caller knows who sent it.
Widget senderBubble(dynamic data,
    {String senderName = '', bool isMine = false}) {
  // The stamp may be a Timestamp, an ISO string or missing entirely; a
  // message with no readable date shows the current time rather than throwing.
  final DateTime t = asDateTime(docField(data, 'created_on')) ?? DateTime.now();

  final String time = formatTime(t);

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
          docText(data, 'msg').text.white.size(16).make(),
          5.heightBox,
          time.text.color(whiteColor.withOpacity(0.5)).make(),
        ],
      ),
    ),
  );
}
