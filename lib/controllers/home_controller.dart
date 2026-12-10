import 'package:emart/consts/consts.dart';


class HomeController extends GetxController{

  @override
  void onInit() {
    getUserName();
    super.onInit();
  }

  var currentNavIndex = 0.obs;

  var userName = '';

  var searchController = TextEditingController();


  getUserName()async{

    // Nobody signed in yet: the shop is browsable without an account.
    final user = auth.currentUser;
    if (user == null) {
      userName = '';
      return;
    }

    // Read the document by id: the rules only allow users/<uid>, so a query
    // filtered on an 'id' field is refused.
    var n = await fireStore.collection(userCollection).doc(user.uid).get().then((value) {
      final data = value.data();
      if (data != null && data['name'] != null) {
        return data['name'];
      }
    });

    userName = n ?? '';

  }

}