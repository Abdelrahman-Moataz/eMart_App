import 'package:flutter/gestures.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/views/legal_screen.dart';

import 'package:emart/controllers/auth_controller.dart';
import 'package:emart/services/auth_errors.dart';
import 'package:emart/widgets_common/auth_error_banner.dart';
import 'package:emart/widgets_common/password_reset_dialog.dart';
import '../../widgets_common/applogo_widget.dart';
import '../../widgets_common/bg_widget.dart';
import '../../widgets_common/custom_textfield.dart';
import '../../widgets_common/our_button.dart';
import '../home_screen/home.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({Key? key}) : super(key: key);

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  bool? isCheck = false;
  var controller = Get.put(AuthController());

  //text controller
  var nameController = TextEditingController();
  var emailController = TextEditingController();
  var passwordController = TextEditingController();
  var passwordRetypeController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return bgWidget(
      Scaffold(
        backgroundColor: Colors.transparent,
        // The keyboard shrinks the body instead of covering the form, and the
        // form scrolls, so the field being typed into stays above it.
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Center(
              child: Column(
            children: [
              (context.screenHeight * 0.1).heightBox,
              appLogoWidget(),
              10.heightBox,
              "Join the $appName".text.fontFamily(bold).white.size(18).make(),
              15.heightBox,

              Obx(
                  ()=> Column(
                  children: [
                    customTextField(hint: nameHint, title: name,controller: nameController,isPass: false),
                    customTextField(hint: emailHint, title: email, controller: emailController, isPass: false),
                    customTextField(hint: passwordHint, title: password, controller: passwordController, isPass: true),
                    customTextField(hint: passwordHint, title: retypePassword, controller: passwordRetypeController, isPass: true),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => showPasswordResetDialog(
                          context,
                          sender: controller.requestPasswordReset,
                          initialEmail: emailController.text,
                        ),
                        child: forgetPassword.text.make(),
                      ),
                    ),
                    AuthErrorBanner(message: controller.authError.value),
                    Column(
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              checkColor: redColor,
                              value: isCheck,
                              onChanged: (newValue) {
                                setState(() {
                                  isCheck = newValue;
                                });
                              },
                            ),
                            10.widthBox,
                            Expanded(
                              child: RichText(
                                text: TextSpan(children: [
                                  TextSpan(
                                    text: tr("I agree to the "),
                                    style: TextStyle(
                                        fontFamily: regular, color: fontGrey),
                                  ),
                                  TextSpan(
                                    text: termsAndCon,
                                                                        recognizer: TapGestureRecognizer()
                                        ..onTap = () => Get.to(() => const LegalScreen(kind: 'terms')),
style: TextStyle(
                                        fontFamily: regular, color: redColor),
                                  ),
                                  TextSpan(
                                    text: " & ",
                                    style: TextStyle(
                                        fontFamily: regular, color: fontGrey),
                                  ),
                                  TextSpan(
                                    text: privacyPolicy,
                                                                        recognizer: TapGestureRecognizer()
                                        ..onTap = () => Get.to(() => const LegalScreen(kind: 'privacy')),
style: TextStyle(
                                        fontFamily: regular, color: redColor),
                                  ),
                                ]),
                              ),
                            ),
                          ],
                        ),

                        5.heightBox,
                        //ourButton().box.width(context.screenWidth - 50).make(),


                       controller.isLoading.value ?
                       const CircularProgressIndicator(
                         valueColor:  AlwaysStoppedAnimation(redColor),
                       ) :

                           ourButton(onPress: ()async{
                             if(isCheck != false){
                               controller.isLoading(true);
                               try{
                                 await controller.signupMethod(context: context, email: emailController.text, password: passwordController.text)
                                     .then((value)  {
                                   return controller.storeUserData(
                                       email: emailController.text,
                                       password: passwordController.text,
                                       name: nameController.text
                                   );
                                 }).then((value) {
                                   VxToast.show(context, msg: loggedIn);
                                   Get.offAll(()=>const Home());
                                 });
                               }catch (e){
                                 await supabase.auth.signOut();
                                 controller.authError.value = friendlyAuthError(e);
                                 controller.isLoading(false);
                               }
                             }

                           }, color: isCheck == true ? redColor : lightGrey, textColor: whiteColor, title: tr("Sign up")).box
                               .width(context.screenWidth - 50)
                               .make(),




                        10.heightBox,

                        //wrapping into gesture detector of velocity x

                        RichText(
                          text: TextSpan(children: [
                            TextSpan(
                                text: alreadyHaveAnAccount,
                                style: TextStyle(
                                  fontFamily: bold,
                                  color: fontGrey,
                                )),
                            TextSpan(
                                text: login,
                                style: TextStyle(
                                  fontFamily: bold,
                                  color: redColor,
                                )),
                          ]),
                        ).onTap(() {
                           Get.to(()=>const LoginScreen());
                        }),
                      ],
                    ),
                  ],
                )
                    .box
                    .white
                    .rounded
                    .padding(const EdgeInsets.all(16))
                    .width(context.screenWidth - 70)
                    .shadowSm
                    .make(),
              ),
            ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
