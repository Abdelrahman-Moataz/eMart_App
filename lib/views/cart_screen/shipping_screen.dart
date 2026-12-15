import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/cart_controller.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/delivery.dart';
import 'package:emart/services/money.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/cart_screen/payment_method.dart';
import 'package:emart/widgets_common/custom_textfield.dart';
import 'package:emart/widgets_common/our_button.dart';

/// Where the order goes, and what delivery costs to get it there.
///
/// The governorate is a list of all 27, and the fee comes from the database for
/// whichever one is picked, so the customer sees the delivery cost in the total
/// before ordering rather than hearing about it on the phone afterwards.
class ShippingDetails extends StatefulWidget {
  const ShippingDetails({Key? key}) : super(key: key);

  @override
  State<ShippingDetails> createState() => _ShippingDetailsState();
}

class _ShippingDetailsState extends State<ShippingDetails> {
  @override
  void initState() {
    super.initState();
    final CartController controller = Get.find<CartController>();
    controller.loadDeliveryZones();
  }

  @override
  Widget build(BuildContext context) {
    final CartController controller = Get.find<CartController>();

    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(Icons.arrow_back_rounded, color: inkColor),
        ),
        title: Text(tr('Shipping Info'),
            style: Ordbek.title.copyWith(fontSize: 16)),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: 60,
          child: ourButton(
            title: tr('Continue'),
            color: brandColor,
            textColor: onBrand,
            onPress: () {
              if (controller.addressController.text.trim().length <= 10) {
                VxToast.show(context, msg: tr('Please fill the form'));
                return;
              }
              if (controller.governorate.value.isEmpty) {
                VxToast.show(context, msg: tr('Choose your governorate'));
                return;
              }
              Get.to(() => const PaymentMethods());
            },
          ),
        ),
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 12,
            bottom: 12 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            customTextField(
                hint: tr("Address"),
                title: tr("Address"),
                controller: controller.addressController),
            customTextField(
                hint: tr("City"),
                title: tr("City"),
                controller: controller.cityController),
            customTextField(
                hint: tr("Postal code"),
                title: tr("Postal code"),
                controller: controller.postalCodeController),
            customTextField(
                hint: tr("phone"),
                title: tr("phone"),
                controller: controller.phoneController),
            16.heightBox,
            Text(tr('Governorate'), style: Ordbek.caption),
            6.heightBox,
            Obx(() {
              if (controller.zonesLoading.value) {
                return Container(
                  height: 52,
                  alignment: Alignment.center,
                  child: const CircularProgressIndicator(strokeWidth: 2),
                );
              }
              final List<DeliveryZone> zones = controller.zones;
              if (zones.isEmpty) {
                // Said where the list belongs, with a way to try again, so the
                // customer is not stuck on a blank gap and a dead button.
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: whiteColor, borderRadius: Ordbek.cardRadius),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          controller.zonesError.value.isEmpty
                              ? tr('The delivery prices could not load')
                              : controller.zonesError.value,
                          style: Ordbek.body.copyWith(color: fontGrey),
                        ),
                      ),
                      TextButton(
                        onPressed: () => controller.loadDeliveryZones(force: true),
                        child: Text(tr('Try again')),
                      ),
                    ],
                  ),
                );
              }
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: whiteColor,
                  borderRadius: Ordbek.cardRadius,
                  border: Border.all(color: const Color(0xFFE7EAEC)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: controller.governorate.value.isEmpty
                        ? null
                        : controller.governorate.value,
                    hint: Text(tr('Choose your governorate'),
                        style: Ordbek.body.copyWith(color: fontGrey)),
                    items: <DropdownMenuItem<String>>[
                      for (final DeliveryZone z in zones)
                        DropdownMenuItem<String>(
                          value: z.code,
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                  child: Text(z.name,
                                      style: Ordbek.body.copyWith(
                                          color: inkColor))),
                              Text(z.feeLabel,
                                  style: Ordbek.caption.copyWith(
                                      color: brandColor,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (String? code) {
                      if (code != null) controller.chooseGovernorate(code);
                    },
                  ),
                ),
              );
            }),
            Obx(() {
              final DeliveryZone? z = controller.chosenZone;
              if (z == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${tr('Delivery to')} ${z.name} · ${z.etaDays} ${tr('days')}',
                  style: Ordbek.caption,
                ),
              );
            }),
            16.heightBox,
            // The total before ordering, with the delivery already in it.
            Obx(() => _Totals(
                  subtotal: controller.totalP.value,
                  delivery: controller.deliveryFee.value.round(),
                  total: controller.grandTotal,
                )),
          ],
        ),
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals(
      {Key? key,
      required this.subtotal,
      required this.delivery,
      required this.total})
      : super(key: key);

  final int subtotal;
  final int delivery;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: whiteColor, borderRadius: Ordbek.cardRadius),
      child: Column(
        children: <Widget>[
          _line(tr('Items'), money(subtotal)),
          const SizedBox(height: 6),
          _line(tr('Delivery'), money(delivery)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(height: 1),
          ),
          _line(tr('Total'), money(total), strong: true),
        ],
      ),
    );
  }

  Widget _line(String label, String value, {bool strong = false}) {
    return Row(
      children: <Widget>[
        Expanded(
            child: Text(label,
                style: (strong ? Ordbek.title : Ordbek.body)
                    .copyWith(fontSize: strong ? 15 : 14))),
        Text(value,
            style: (strong ? Ordbek.title : Ordbek.body).copyWith(
                fontSize: strong ? 16 : 14,
                color: strong ? brandColor : inkColor,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w500)),
      ],
    );
  }
}
