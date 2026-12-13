import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/profile_controller.dart';
import 'package:emart/widgets_common/bg_widget.dart';
import 'package:emart/widgets_common/auth_error_banner.dart';
import 'package:emart/widgets_common/custom_textfield.dart';
import 'package:emart/widgets_common/our_button.dart';
import 'package:emart/services/doc.dart';

class EditProfilePassword extends StatelessWidget {
  final dynamic data;

  const EditProfilePassword({Key? key, this.data}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    var controller = Get.find<ProfileController>();
    // controller.nameController.text = data['name'];
    // controller.passController.text = data['password'];

    return bgWidget(
      Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(),
        body: Obx(
          () => SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // /// if data image url and controller path is empty
                //
                // data['imageUrl'] == '' && controller.profileImPath.isEmpty
                //     ? Image.asset(
                //         imgProfile2,
                //         width: 100,
                //         fit: BoxFit.cover,
                //       ).box.roundedFull.clip(Clip.antiAlias).make()
                //
                //     ///if data is not empty but controller path in empty
                //
                //     : data['imageUrl'] != '' && controller.profileImPath.isEmpty
                //         ? Image.network(
                //             data['imageUrl'],
                //             width: 100,
                //             fit: BoxFit.cover,
                //           ).box.roundedFull.clip(Clip.antiAlias).make()
                //
                //         /// else if controller path is not empty but data image url is
                //
                //         : Image.file(
                //             File(controller.profileImPath.value),
                //             width: 100,
                //             fit: BoxFit.cover,
                //           ).box.roundedFull.clip(Clip.antiAlias).make(),
                // 10.heightBox,

                // ourButton(
                //     onPress: () {
                //       controller.changeImage(context);
                //     },
                //     color: redColor,
                //     textColor: whiteColor,
                //     title: tr("Change")),

                // const Divider(),
                // 20.heightBox,
                // customTextField(
                //   controller: controller.nameController,
                //   hint: nameHint,
                //   title: name,
                //   isPass: false,
                // ),
                10.heightBox,
                customTextField(
                  controller: controller.oldPassController,
                  hint: passwordHint,
                  title: oldPass,
                  isPass: true,
                ),
                10.heightBox,

                customTextField(
                  controller: controller.newPassController,
                  hint: passwordHint,
                  title: newPass,
                  isPass: true,
                ),

                // A failed change says why, in words, under the fields.
                AuthErrorBanner(message: controller.passwordError.value),

                20.heightBox,
                controller.isLoading.value
                    ? const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(redColor),
                      )
                    : SizedBox(
                        width: context.screenWidth - 60,
                        child: ourButton(
                            onPress: () async {
                              controller.isLoading(true);

                              // if image is not selected
                              // if (controller.profileImPath.value.isNotEmpty) {
                              //   await controller.uploadProfileImage();
                              // } else {
                              //   controller.profileImageLink = data['imageUrl'];
                              // }

                              // The password is checked by Firebase Auth, not
                              // by comparing against a copy in the database.
                              final String? error =
                                  await controller.changeAuthPassword(
                                email: docText(data, 'email'),
                                password: controller.oldPassController.text,
                                newPassword: controller.newPassController.text,
                              );
                              if (error == null) {
                                await controller.updateProfile(
                                  imgUrl: controller.profileImageLink,
                                  name: controller.nameController.text,
                                );
                                controller.oldPassController.clear();
                                controller.newPassController.clear();
                                controller.passwordError.value = null;
                                VxToast.show(context,
                                    msg: tr('Password changed'));
                              } else {
                                controller.isLoading(false);
                                controller.passwordError.value = error;
                              }
                            },
                            color: redColor,
                            textColor: whiteColor,
                            title: tr("save"))),
              ],
            )
                .box
                .white
                .shadowSm
                .padding(const EdgeInsets.all(16))
                .margin(const EdgeInsets.only(top: 50, left: 12, right: 12))
                .rounded
                .make(),
          ),
        ),
      ),
    );
  }
}
