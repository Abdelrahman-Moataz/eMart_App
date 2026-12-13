import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/home_controller.dart';
import 'package:emart/services/data_errors.dart';
import 'package:emart/services/store.dart';

class ChatsController extends GetxController {
  @override
  void onInit() {
    getChatId();
    super.onInit();
  }

  var friendName = Get.arguments[0];
  var friendId = Get.arguments[1];

  var senderName = Get.find<HomeController>().userName;

  var msgController = TextEditingController();

  /// The conversation's id: the two user ids in a fixed order, computed by the
  /// database function so both sides land in the same conversation.
  String chatDocId = '';

  var isLoading = false.obs;

  var error = ''.obs;

  getChatId() async {
    isLoading(true);
    error('');

    try {
      // One call that works whether the conversation is new or already there.
      // The id is derived from the pair, so a second call cannot open a second
      // conversation, and both people are added as members in the same write.
      chatDocId = await Store.openChat(
        friendId: '$friendId',
        friendName: '$friendName',
        senderName: senderName,
      );
    } catch (e) {
      // A refused write must not leave the screen on a spinner for ever, and
      // the sentence on the screen has to be one a customer can act on.
      error(friendlyDataError(e));
    } finally {
      isLoading(false);
    }
  }

  sendMsg(String msg) async {
    if (msg.trim().isEmpty || chatDocId.isEmpty) return;
    try {
      // The message row is the only write: a trigger moves the conversation's
      // last message and its date, so the list and the chat cannot disagree.
      await Store.sendMessage(chatDocId, msg);
      msgController.clear();
    } catch (e) {
      Get.snackbar(friendlyDataError(e), '', snackPosition: SnackPosition.BOTTOM);
    }
  }
}
