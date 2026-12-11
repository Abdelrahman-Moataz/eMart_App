import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/chat_controller.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/chat_screen/components/sender_buble.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';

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

  Stream<QuerySnapshot<Map<String, dynamic>>>? _messages;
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
        _error = '$e';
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
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controller.msgController,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                          borderSide: BorderSide(color: textfieldGrey)),
                      focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: textfieldGrey)),
                      hintText: tr('Type a message...'),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    controller.sendMsg(controller.msgController.text);
                    controller.msgController.clear();
                  },
                  icon: const Icon(Icons.send),
                ),
              ],
            )
                .box
                .height(80)
                .padding(const EdgeInsets.all(12))
                .margin(const EdgeInsets.only(bottom: 8))
                .make(),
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
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _messages,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return EmptyState(
            icon: Icons.cloud_off_rounded,
            title: tr('The messages could not load'),
            subtitle: '${snapshot.error}',
          );
        }
        if (!snapshot.hasData) return const ChatLoading();
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: tr('No messages yet'),
            subtitle: tr('Say hello to the shop'),
          );
        }
        return ListView(
          children: docs.map((data) {
            return Align(
              alignment: data['uid'] == currentUser!.uid
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: senderBubble(data),
            );
          }).toList(),
        );
      },
    );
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
