import 'package:emart/services/image_helper.dart';
import 'dart:io';

import 'package:emart/consts/consts.dart';
import 'package:emart/services/auth_errors.dart';
import 'package:emart/services/store.dart';
import 'package:flutter/services.dart';

class ProfileController extends GetxController {
  var profileImPath = ''.obs;
  var profileImageLink = '';
  var isLoading = false.obs;

  ///textField

  var nameController = TextEditingController();
  var oldPassController = TextEditingController();
  var newPassController = TextEditingController();

  /// The last password-change failure, already phrased for a person.
  var passwordError = Rxn<String>();

  changeImage(context) async {
    try {
      final img = await ImagePicker()
          .pickImage(source: ImageSource.gallery, imageQuality: 70);
      if (img == null) return;
      profileImPath.value = img.path;
    } on PlatformException catch (e) {
      VxToast.show(context,
          msg: friendlyError(e, fallback: 'Could not open your photos'));
    }
  }

  ///upload profile image
  ///
  /// The photo goes to the profile-images bucket and the row keeps its URL, so
  /// a profile document stays small. The screen still shows either shape: the
  /// avatar widget accepts a data URI from an older row and a URL from this.
  uploadProfileImage() async {
    final bytes = await File(profileImPath.value).readAsBytes();
    final encoded = await encodeProfileImage(bytes);
    if (encoded != null) profileImageLink = encoded;
  }

  /// Name and photo only. A password is never written to the database.
  updateProfile({name, imgUrl}) async {
    await Store.saveProfile(<String, dynamic>{
      'name': '$name',
      'image_url': '$imgUrl',
    });
    isLoading(false);
  }

  updateProfileName({name}) async {
    await Store.saveProfile(<String, dynamic>{
      'name': '$name',
    });
    isLoading(false);
  }

  updateProfileImage({imgUrl}) async {
    await Store.saveProfile(<String, dynamic>{
      'image_url': '$imgUrl',
    });
    isLoading(false);
  }

  /// Changes the password: the current one is checked by signing in again, then
  /// the new one is set. The update is awaited, so a failure reaches the screen
  /// instead of vanishing into a print().
  Future<String?> changeAuthPassword(
      {required String email,
      required String password,
      required String newPassword}) async {
    passwordError.value = null;
    if (newPassword.trim().length < 6) {
      return AuthMessages.weakPassword();
    }
    try {
      await supabase.auth.signInWithPassword(email: email, password: password);
      await Store.changePassword(newPassword);
      return null;
    } catch (e) {
      return friendlyAuthError(e);
    }
  }
}
