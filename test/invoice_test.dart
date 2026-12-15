import 'package:emart/services/delivery.dart';
import 'package:emart/services/invoice.dart';
import 'package:emart/views/order_screen/invoice_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  setUp(() => Get.testMode = true);

  test('an invoice adds up: items, delivery, total', () {
    final Invoice inv = Invoice.fromOrder(<String, dynamic>{
      'order_code': 'EM-261215-1234',
      'order_by_name': 'Nour',
      'order_by_phone': '01000000000',
      'order_by_address': '12 Nile Street',
      'order_by_city': 'Alexandria',
      'delivery_governorate': 'alexandria',
      'subtotal': 200,
      'delivery_fee': 55,
      'total_amount': '255',
      'payment_method': 'Cash on Delivery',
      'payment_status': 'unpaid',
      'orders': <dynamic>[
        <String, dynamic>{'title': 'Item', 'qty': 2, 'tPrice': '100'},
      ],
    });

    expect(inv.subtotal, 200);
    expect(inv.delivery, 55);
    expect(inv.total, 255);
    expect(inv.lines.single.total, 200);
    // The code is resolved to the name the customer reads, not left as a slug.
    expect(inv.governorate, 'الإسكندرية');
    expect(inv.fileName, 'ordbek-invoice-EM-261215-1234.pdf');
  });

  test('an order placed before delivery existed still adds up', () {
    final Invoice inv = Invoice.fromOrder(<String, dynamic>{
      'order_code': 'OLD-1',
      'total_amount': '300',
      'orders': <dynamic>[
        <String, dynamic>{'title': 'A', 'qty': 2, 'tPrice': '100'},
        <String, dynamic>{'title': 'B', 'qty': 1, 'tPrice': '100'},
      ],
    });
    // No subtotal and no fee on the row: the lines say 300, delivery is 0.
    expect(inv.subtotal, 300);
    expect(inv.delivery, 0);
    expect(inv.total, 300);
  });

  test('a governorate row is read with its own price and name', () {
    final DeliveryZone? z = DeliveryZone.fromRow(<String, dynamic>{
      'code': 'alexandria',
      'name_ar': 'الإسكندرية',
      'name_en': 'Alexandria',
      'fee': 55,
      'eta_days': 2,
    });
    expect(z, isNotNull);
    expect(z!.fee, 55);
    expect(z.etaDays, 2);
    expect(z.name, 'الإسكندرية');
  });

  test('the PDF is a real PDF file', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final Invoice inv = Invoice.fromOrder(<String, dynamic>{
      'order_code': 'EM-261215-1234',
      'order_by_name': 'Nour',
      'subtotal': 200,
      'delivery_fee': 55,
      'total_amount': '255',
      'orders': <dynamic>[
        <String, dynamic>{'title': 'Item', 'qty': 2, 'tPrice': '100'},
      ],
    });
    final List<int> bytes = await buildInvoicePdf(inv);
    expect(bytes.length, greaterThan(1000));
    // Every PDF starts with %PDF.
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
