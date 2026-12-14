import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/chat_controller.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/chat_screen/components/sender_buble.dart';
import 'package:emart/widgets_common/custom_textfield.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';
import 'package:emart/services/data_errors.dart';
import 'package:emart/services/doc.dart';

/// One conversation.
///
/// The message stream is created once, when the conversation is known, and
/// kept: building it inside build() restarted the query on every rebuild, and
/// because the composer sits in the same tree, every keystroke started the
/// query again, so the list never settled and the screen looked empty for a
/// long time.
class ChatScreen extends StatefulWidget {
  const ChatScreen({Key? key}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatsController controller = Get.put(ChatsController());

  Stream<List<Map<String, dynamic>>>? _messages;
  bool _opening = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      await controller.getChatId();
      if (!mounted) return;
      setState(() {
        _messages =
            FireStoreServices.getChatMessages(controller.chatDocId.toString());
        _opening = false;
        _error = controller.error.value.isEmpty
            ? null
            : controller.error.value;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _opening = false;
        _error = friendlyDataError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: whiteColor,
      appBar: AppBar(
        title: '${controller.friendName}'
            .text
            .fontFamily(semibold)
            .color(darkFontGrey)
            .make(),
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Expanded(child: _body()),
            10.heightBox,
            ChatComposer(
              msgController: controller.msgController,
              onSend: () {
                controller.sendMsg(controller.msgController.text);
                controller.msgController.clear();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (_opening) return const ChatLoading();
    if (_error != null) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: tr('The messages could not load'),
        subtitle: _error,
      );
    }
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _messages,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.cloud_off_rounded,
            title: tr('The messages could not load'),
            subtitle: friendlyDataError(snapshot.error!),
          );
        }
        if (!snapshot.hasData) return const ChatLoading();
        final docs = snapshot.data!;
        if (docs.isEmpty) {
          return EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: tr('No messages yet'),
            subtitle: tr('Say hello to the shop'),
          );
        }
        return ChatMessageList(
          docs: docs,
          // The other side's name, not the shopper's own: the shopper's
          // messages are labelled "You".
          senderName: '${controller.friendName}',
        );
      },
    );
  }
}

/// The conversation, newest message at the bottom.
///
/// The list is reversed: it opens at the newest message and stays there when a
/// new one arrives or the keyboard opens.
class ChatMessageList extends StatelessWidget {
  const ChatMessageList(
      {Key? key, required this.docs, this.senderName = ''})
      : super(key: key);

  final List<Map<String, dynamic>> docs;
  final String senderName;

  @override
  Widget build(BuildContext context) {
    final String? myUid = signedInUid();
    final List<Map<String, dynamic>> newestFirst =
        docs.reversed.toList();
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: newestFirst.length,
      itemBuilder: (context, index) {
        final data = newestFirst[index];
        final bool mine = docText(data, 'uid') == myUid;
        return Align(
          // End and start, not left and right: in Arabic the whole row mirrors,
          // and a shopper's own messages swap sides with it.
          alignment: mine
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: senderBubble(data,
              senderName: mine ? tr('You') : senderName, isMine: mine),
        );
      },
    );
  }
}

/// The signed-in shopper's id, or null when there is no session to read.
///
/// A signed-out app must not crash the conversation: `currentUser` itself
/// throws when Firebase has not started.
String? signedInUid() {
  try {
    return currentUser?.uid;
  } catch (_) {
    return null;
  }
}

/// The row that types and sends a message.
///
/// It is a sibling of the message list inside a Column, and the Scaffold
/// shrinks its body for the keyboard, so the composer sits above the keyboard
/// rather than behind it.
class ChatComposer extends StatelessWidget {
  const ChatComposer(
      {Key? key, required this.msgController, required this.onSend})
      : super(key: key);

  final TextEditingController msgController;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: msgController,
            scrollPadding: keyboardScrollPadding(context),
            decoration: InputDecoration(
              border:
                  OutlineInputBorder(borderSide: BorderSide(color: textfieldGrey)),
              focusedBorder:
                  OutlineInputBorder(borderSide: BorderSide(color: textfieldGrey)),
              hintText: tr('Type a message...'),
            ),
          ),
        ),
        IconButton(
          onPressed: onSend,
          icon: const Icon(Icons.send),
        ),
      ],
    )
        .box
        .height(80)
        .padding(const EdgeInsets.all(12))
        .margin(const EdgeInsets.only(bottom: 8))
        .make();
  }
}

/// What the conversation shows while it opens.
class ChatLoading extends StatelessWidget {
  const ChatLoading({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            height: 26,
            width: 26,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation(brandColor),
            ),
          ),
          12.heightBox,
          Text(
            tr('Loading the conversation'),
            style: Ordbek.caption.copyWith(color: fontGrey),
          ),
        ],
      ),
    );
  }
}
