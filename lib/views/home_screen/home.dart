import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/home_controller.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/cart_screen/cart_screen.dart';
import 'package:emart/views/category_screen/category_screen.dart';
import 'package:emart/views/home_screen/homeScreen.dart';
import 'package:emart/views/profile_screen/profile_screen.dart';
import 'package:emart/widgets_common/exit_dialog.dart';
import 'package:emart/widgets_common/sign_in_required.dart';

class Home extends StatelessWidget {
  const Home({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(HomeController());

    // Read the live user: the `currentUser` global is captured when the app
    // starts, before anyone signs in.
    final signedIn = signedInUser != null;

    final navBody = [
      const HomeScreen(),
      const CategoryScreen(),
      signedIn ? const CartScreen() : const SignInRequired(what: 'Your cart'),
      signedIn
          ? const ProfileScreen()
          : const SignInRequired(what: 'Your account'),
    ];

    final navItems = <_NavItem>[
      _NavItem(Icons.home_rounded, tr('Home')),
      _NavItem(Icons.grid_view_rounded, tr('Categories')),
      _NavItem(Icons.shopping_cart_rounded, tr('Cart')),
      _NavItem(Icons.person_rounded, tr('Account')),
    ];

    return WillPopScope(
      onWillPop: () async {
        showDialog(
          barrierDismissible: false,
          context: context,
          builder: (context) => exitDialog(context),
        );
        return false;
      },
      child: Scaffold(
        backgroundColor: surfaceColor,
        // Scaffold's body is a layout slot, not a Flex: an Expanded here
        // throws "Incorrect use of ParentDataWidget" and the whole screen
        // paints nothing, which is the white screen users saw after the
        // splash.
        body: Obx(
          () => navBody.elementAt(controller.currentNavIndex.value),
        ),
        bottomNavigationBar: Obx(() {
          final int current = controller.currentNavIndex.value;
          return Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: whiteColor,
              borderRadius: Ordbek.pillRadius,
              boxShadow: Ordbek.liftShadow,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(navItems.length, (i) {
                final bool active = i == current;
                final _NavItem item = navItems[i];
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      controller.currentNavIndex.value = i;
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: active ? brandSoft : Colors.transparent,
                        borderRadius: Ordbek.pillRadius,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            item.icon,
                            size: 22,
                            color: active ? brandColor : fontGrey,
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            child: active
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Ordbek.caption.copyWith(
                                        color: brandColor,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11,
                                      ),
                                    ),
                                  )
                                : const SizedBox(width: 0, height: 0),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}

/// One tab in the bottom bar.
class _NavItem {
  const _NavItem(this.icon, this.label);

  final IconData icon;
  final String label;
}
