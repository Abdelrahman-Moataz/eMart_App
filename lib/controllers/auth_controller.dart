import 'package:emart/consts/consts.dart';
import 'package:emart/services/push.dart';
import 'package:emart/services/auth_errors.dart';
import 'package:emart/services/store.dart';

class AuthController extends GetxController {
  var isLoading = false.obs;

  /// The last auth failure, already phrased for a person. Null when there is
  /// nothing to show under the fields.
  var authError = Rxn<String>();

  ///text controller

  var emailController = TextEditingController();
  var passwordController = TextEditingController();

  ///login method

  Future<AuthResponse?> loginMethod({context}) async {
    AuthResponse? response;
    authError.value = null;

    try {
      response = await supabase.auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
    } catch (e) {
      // Every failure, not only AuthException: one actionable sentence on the
      // screen, the raw error to the log. An uncaught error here would leave
      // the button spinning with nothing said.
      authError.value = friendlyAuthError(e);
    }
    return response;
  }

  ///signup method

  Future<AuthResponse?> signupMethod({email, password, context}) async {
    AuthResponse? response;
    authError.value = null;

    try {
      response = await supabase.auth.signUp(email: email, password: password);
      // With "Confirm email" on, the account is made but there is no session
      // yet, and the screen must say so instead of walking into a signed-out
      // shop. The project setting is the fix, not the app.
      if (response.session == null && response.user != null) {
        authError.value = AuthMessages.emailNotConfirmed();
      }
    } catch (e) {
      authError.value = friendlyAuthError(e);
    }
    return response;
  }

  /// Asks the backend to email a password-reset link. Returns null when the
  /// person should be told a link is on its way, or the sentence to show when
  /// the request failed. An address with no account returns null as well, so
  /// the screen never says which emails exist.
  Future<String?> requestPasswordReset(String email) async {
    final String address = email.trim();
    if (address.isEmpty) return AuthMessages.missingEmail();
    try {
      await supabase.auth.resetPasswordForEmail(address);
      return null;
    } catch (e) {
      return passwordResetError(e);
    }
  }

  ///storing data method
  storeUserData({name, password, email}) async {
    final String? me = Store.uid;
    if (me == null) return;
    // The password is never written to the database. Sign-in goes through the
    // auth service, which stores only a hash of it.
    await Store.saveProfile(<String, dynamic>{
      'name': '$name',
      'email': '$email',
      'image_url': '',
      'cart_count': '00',
      'wishlist_count': '00',
      'order_count': '00',
    });
  }

  ///signOut method

  signOutMethod(context) async {
    try {
      // This phone must stop receiving the account's notifications before the
      // session goes, because the token row belongs to the account.
      await Push.forgetToken();
      await supabase.auth.signOut();
    } catch (e) {
      VxToast.show(context, msg: friendlyError(e));
    }
  }
}
