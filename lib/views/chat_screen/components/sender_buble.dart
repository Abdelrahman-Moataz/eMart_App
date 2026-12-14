import 'package:emart/consts/consts.dart';
import 'package:emart/services/dates.dart';
import 'package:emart/services/doc.dart';

/// One message in a conversation.
///
/// The two sides are told apart by colour, not only by side: the shop's
/// messages are teal with white text, the shopper's are light grey with dark
/// text. Each one carries the name of who wrote it above the text, because two
/// dark bubbles on the same screen told nobody anything.
Widget senderBubble(dynamic data,
    {String senderName = '', bool isMine = false}) {
  // The stamp may be a Timestamp, an ISO string or missing entirely; a
  // message with no readable date shows the current time rather than throwing.
  final DateTime t = asDateTime(docField(data, 'created_on')) ?? DateTime.now();

  final String time = formatTime(t);

  final bool mine = isMine;
  final Color background = mine ? brandColor : lightGrey;
  final Color text = mine ? whiteColor : inkColor;
  final Color meta = mine ? whiteColor.withOpacity(0.7) : fontGrey;

  // No forced text direction: the side of the screen already says who spoke,
  // and forcing rtl here turned an English message into "?Yes, five left".
  return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: mine
            ? const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(4),
              )
            : const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (senderName.trim().isNotEmpty)
            Text(
              senderName,
              style: TextStyle(
                fontSize: 12,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: meta,
              ),
            ),
          3.heightBox,
          Text(
            docText(data, 'msg'),
            style: TextStyle(fontSize: 15, height: 1.35, color: text),
          ),
          4.heightBox,
          Text(
            time,
            style: TextStyle(fontSize: 10, height: 1.2, color: meta),
          ),
      ],
    ),
  );
}
