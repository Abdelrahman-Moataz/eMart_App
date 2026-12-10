import 'package:emart/l10n/tr.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/cart_controller.dart';
import 'package:emart/views/cart_screen/payment_method.dart';
import 'package:emart/widgets_common/custom_textfield.dart';
import 'package:emart/widgets_common/our_button.dart';

class ShippingDetails extends StatelessWidget {
  const ShippingDetails({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {

    var controller = Get.find<CartController>();

    return Scaffold(
      backgroundColor: whiteColor,
      appBar: AppBar(
        title: tr("Shipping Info")
            .text
            .fontFamily(semibold)
            .color(darkFontGrey)
            .make(),
      ),
      bottomNavigationBar: SizedBox(
        height: 60,
        child: ourButton(
          onPress: () {
            if(controller.addressController.text.length > 10){
              Get.to(()=> const PaymentMethods());
            }else{
              VxToast.show(context, msg: tr("Please fill the form"));
            }
          },
          color: redColor,
          textColor: whiteColor,
          title: tr("Continue"),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            customTextField(hint: tr("Address"), isPass: false, title: tr("Address"), controller: controller.addressController),
            customTextField(hint: tr("City"), isPass: false, title: tr("City"), controller: controller.cityController),
            customTextField(hint: tr("State"), isPass: false, title: tr("State"), controller:  controller.stateController),
            customTextField(hint: tr("Postal code"), isPass: false, title: tr("Postal code"), controller:  controller.postalCodeController),
            customTextField(hint: tr("phone"), isPass: false, title: tr("phone"), controller:  controller.phoneController),

          ],
        ),
      ),

    );
  }
}
