


import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/home_controller.dart';

class ChatsController extends GetxController{


  @override
  void onInit() {
    getChatId();
    super.onInit();
  }

  var chats = fireStore.collection(chatsCollection);

  var friendName = Get.arguments[0];
  var friendId = Get.arguments[1];

  var senderName = Get.find<HomeController>().userName;
  var currentId = currentUser!.uid;

  var msgController = TextEditingController();

  dynamic chatDocId;

  var isLoading = false.obs;

  var error = ''.obs;

  getChatId()async {

    isLoading(true);
    error('');

    // One document per pair of users, under an id both sides can compute.
    // The previous version looked the pair up with a map-equality query, which
    // could create duplicate chats and cannot be authorised by security rules.
    final ids = [friendId.toString(), currentId.toString()]..sort();
    chatDocId = ids.join('_');

    final chatRef = chats.doc(chatDocId);
    try {
    final existing = await chatRef.get();
    if (!existing.exists) {
      await chatRef.set({
        'created_on': null,
        'last_msg': '',
        'users': {friendId: null, currentId: null},
        'toId': friendId,
        'fromId': currentId,
        'friend_name': friendName,
        'sender_name': senderName,
      });
    }

    } catch (e) {
      // A refused read must not leave the screen on a spinner for ever.
      error('$e');
    } finally {
      isLoading(false);
    }
  }


  sendMsg(String msg)async {
    if(msg.trim().isNotEmpty){
      chats.doc(chatDocId).update({
        'created_on': FieldValue.serverTimestamp(),
        'last_msg':msg,
        'toId': friendId,
        'fromId': currentId,
        'sender_name': senderName,
      });
      
      
      chats.doc(chatDocId).collection(messagesCollection).doc().set({
        'created_on': FieldValue.serverTimestamp(),
        'msg':msg,
        'uid': currentId,

      });
      
    }
    }


}