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


  updateProfile({name, password, imgUrl}) async {
    var store = fireStore.collection('users').doc(currentUser!.uid);
    await store.set({
      'name': name,
      'password': password,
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

  changeAuthPassword({email, password, newPassword}) async {
    final cred = EmailAuthProvider.credential(email: email, password: password);

    await currentUser!.reauthenticateWithCredential(cred).then((value) {
      currentUser!.updatePassword(newPassword);
    }).catchError((error) {
      print(error.toString());
    });
  }
}
