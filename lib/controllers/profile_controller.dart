import 'package:emart/services/image_helper.dart';
import 'dart:io';

import 'package:emart/consts/consts.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';

class ProfileController extends GetxController {
  var profileImPath = ''.obs;
  var profileImageLink = '';
  var isLoading = false.obs;

  ///textField

  var nameController = TextEditingController();
  var oldPassController = TextEditingController();
  var newPassController = TextEditingController();

  changeImage(context) async {
    try {
      final img = await ImagePicker()
          .pickImage(source: ImageSource.gallery, imageQuality: 70);
      if (img == null) return;
      profileImPath.value = img.path;
    } on PlatformException catch (e) {
      VxToast.show(context, msg: e.toString());
    }
  }

  ///upload profile image
  uploadProfileImage() async {
    // The photo is stored as a base64 data URI on the user document, because
    // this project cannot use Cloud Storage on the free plan.
    final bytes = await File(profileImPath.value).readAsBytes();
    final encoded = await encodeProfileImage(bytes);
    if (encoded != null) profileImageLink = encoded;
  }


  /// Name and photo only. A password is never written to the database: the
  /// rules refuse it, and storing one in plain text would be a hole even if
  /// they did not.
  updateProfile({name, imgUrl}) async {
    var store = fireStore.collection('users').doc(currentUser!.uid);
    await store.set({
      'name': name,
      'imageUrl': imgUrl,
    }, SetOptions(merge: true));
    isLoading(false);
  }

  updateProfileName({name}) async {
    var store = fireStore.collection('users').doc(currentUser!.uid);
    await store.set({
      'name': name,
    }, SetOptions(merge: true));
    isLoading(false);
  }

  updateProfileImage({imgUrl}) async {
    var store = fireStore.collection('users').doc(currentUser!.uid);
    await store.set({
      'imageUrl': imgUrl,
    }, SetOptions(merge: true));
    isLoading(false);
  }

  /// Changes the password through Firebase Auth: re-authenticate with the
  /// current one, then set the new one. The update is awaited, so a failure
  /// reaches the screen instead of vanishing into a print().
  Future<String?> changeAuthPassword(
      {required String email,
      required String password,
      required String newPassword}) async {
    if (newPassword.trim().length < 6) {
      return 'Password must be at least 6 characters';
    }
    final cred = EmailAuthProvider.credential(email: email, password: password);
    try {
      await currentUser!.reauthenticateWithCredential(cred);
      await currentUser!.updatePassword(newPassword);
      return null;
    } catch (e) {
      return '$e';
    }
  }
}
