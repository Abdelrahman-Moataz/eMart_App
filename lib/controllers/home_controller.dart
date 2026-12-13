import 'package:emart/consts/consts.dart';
import 'package:emart/services/store.dart';

class HomeController extends GetxController {
  @override
  void onInit() {
    getUserName();
    super.onInit();
  }

  var currentNavIndex = 0.obs;

  var userName = '';

  var searchController = TextEditingController();

  getUserName() async {
    // Nobody signed in yet: the shop is browsable without an account.
    final user = signedInUser;
    if (user == null) {
      userName = '';
      return;
    }

    // The profile row is read by id, which the policy allows for its owner.
    try {
      final List<Map<String, dynamic>> rows = await Store.once(
        (db) => db.from('profiles').select('name').eq('id', user.uid).limit(1),
      );
      final String name = rows.isEmpty ? '' : '${rows.first['name'] ?? ''}'.trim();
      userName = name;
    } catch (_) {
      // A name is a convenience: the shop works without it.
      userName = '';
    }
  }
}
