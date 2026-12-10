import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/views/auth_screen/login_screen.dart';
import 'package:emart/widgets_common/bg_widget.dart';
import 'package:emart/widgets_common/our_button.dart';

/// Body for the tabs that need an account.
///
/// The catalogue is readable without signing in, so a fresh install opens on
/// the shop. Cart, wishlist, orders and profile show this instead of crashing
/// on a missing user.
class SignInRequired extends StatelessWidget {
  const SignInRequired({Key? key, required this.what}) : super(key: key);

  final String what;

  @override
  Widget build(BuildContext context) {
    return bgWidget(Scaffold(
        backgroundColor: Colors.transparent,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 56, color: whiteColor),
              16.heightBox,
              what.text.fontFamily(semibold).size(18).color(whiteColor).makeCentered(),
              8.heightBox,
              tr("Sign in to see this page.")
                  .text
                  .color(whiteColor)
                  .makeCentered(),
              24.heightBox,
              ourButton(
                color: whiteColor,
                textColor: brandColor,
                title: tr("Sign in"),
                onPress: () => Get.to(() => const LoginScreen()),
              ).box.width(context.screenWidth - 100).make(),
            ],
          ),
        ),
      ),
    ));
  }
}
