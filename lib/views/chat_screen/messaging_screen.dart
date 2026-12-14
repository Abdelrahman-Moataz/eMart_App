import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/views/chat_screen/chat_screen.dart';
import 'package:emart/widgets_common/loading_indecator.dart';
import 'package:emart/services/doc.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: whiteColor,
      appBar: AppBar(
        title: "My Messages".text.color(darkFontGrey).fontFamily(semibold).make(),
      ),

      body: StreamBuilder(
        stream: FireStoreServices.getAllMessages(),
        builder: (BuildContext context,
            AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
          if (snapshot.hasError) {
            return LoadFailed(error: snapshot.error);
          }
          if(!snapshot.hasData){
            return Center(
              child: loadingIndicator(),
            );
          }else if(snapshot.data!.isEmpty){
            return tr("No messages yet!").text.color(darkFontGrey).makeCentered();
          }else{
            var data = snapshot.data!;
            return Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  Expanded(child: ListView.builder(
                    itemCount: data.length,
                      itemBuilder: (BuildContext context, int index){
                      return Card(
                        child: ListTile(
                          onTap: (){
                            Get.to(()=> const ChatScreen(),
                              arguments: [
                                docText(data[index], 'friend_name'),
                                docText(data[index], 'to_id',
                                    fallback: docText(data[index], 'toId')),
                              ],
                            );
                          },
                          leading: const CircleAvatar(
                            backgroundColor: redColor,
                            child: Icon(
                              Icons.person,
                              color: whiteColor,
                            ),
                          ),
                          title: docText(data[index], 'friend_name')
                              .text
                              .fontFamily(semibold)
                              .color(darkFontGrey)
                              .make(),
                          subtitle: docText(data[index], 'last_msg').text.make(),
                        ),
                      );
                      },
                  ),
                  ),
                ],
              ),
            );
          }
        },
      ),


    );
  }
}
