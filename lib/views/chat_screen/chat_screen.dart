import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/chat_controller.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/views/chat_screen/components/sender_buble.dart';
import 'package:emart/widgets_common/loading_indecator.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {

    var controller = Get.put(ChatsController());


    


    return Scaffold(
      backgroundColor: whiteColor,
      appBar: AppBar(
        title: "${controller.friendName}".text.fontFamily(semibold).color(darkFontGrey).make(),
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            Obx(()=>
                controller.isLoading.value ? Center(child: loadingIndicator(),) :

                Expanded(
                child: StreamBuilder(
                  stream: FireStoreServices.getChatMessages(controller.chatDocId.toString()),
                  builder: (BuildContext context, AsyncSnapshot<QuerySnapshot> snapshot){
                    if (snapshot.hasError) {
                      return EmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: tr('The messages could not load'),
                        subtitle: '${snapshot.error}',
                      );
                    }
                    if(!snapshot.hasData){
                      return Center(child: loadingIndicator(),);
                    }else if(snapshot.data!.docs.isEmpty){
                      return EmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: tr('No messages yet'),
                        subtitle: tr('Say hello to the shop'),
                      );
                    }else{
                      return ListView(
                        children: snapshot.data!.docs.mapIndexed((currentValue, index) {
                          var data = snapshot.data!.docs[index];
                          return Align(
                            alignment:  data['uid'] == currentUser!.uid ? Alignment.centerRight : Alignment.centerLeft,
                              child: senderBubble(data)
                          );
                        }).toList(),
                      );
                    }
                  },
                )
              ),
            ),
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
                        hintText: tr("Type a message...")),
                  ),
                ),
                IconButton(onPressed: () {

                  controller.sendMsg(controller.msgController.text);
                  controller.msgController.clear();
                  
                }, icon: const Icon(Icons.send)),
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
}
