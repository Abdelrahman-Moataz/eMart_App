import 'package:emart/l10n/tr.dart';
import 'package:emart/services/delivery.dart';
import 'package:emart/services/doc.dart';
import 'package:emart/services/money.dart';
import 'package:emart/services/product_fields.dart';

/// One line on an invoice, worked out from an order and its items.
class InvoiceLine {
  const InvoiceLine({
    required this.title,
    required this.qty,
    required this.unit,
    required this.total,
  });

  final String title;
  final int qty;
  final int unit;
  final int total;
}

/// Everything an invoice says, in one place, so the screen and the PDF cannot
/// disagree and the arithmetic can be tested without a phone.
class Invoice {
  const Invoice({
    required this.orderCode,
    required this.date,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.city,
    required this.governorate,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.lines,
    required this.subtotal,
    required this.delivery,
    required this.total,
  });

  final String orderCode;
  final String date;
  final String customerName;
  final String phone;
  final String address;
  final String city;
  final String governorate;
  final String paymentMethod;
  final String paymentStatus;
  final List<InvoiceLine> lines;
  final int subtotal;
  final int delivery;
  final int total;

  /// Items summed from the lines when the order carries no subtotal (orders
  /// placed before delivery existed), so an old order still adds up.
  static Invoice fromOrder(Map<String, dynamic> order) {
    final List<Map<String, dynamic>> items = docMaps(order, 'orders');

    final List<InvoiceLine> lines = <InvoiceLine>[];
    for (final Map<String, dynamic> item in items) {
      final int qty = int.tryParse('${docField(item, 'qty') ?? 1}') ?? 1;
      final int unit = moneyValue(docField(item, 'tPrice') ?? item['t_price']);
      lines.add(InvoiceLine(
        title: docText(item, 'title', fallback: tr('Item')),
        qty: qty,
        unit: unit,
        total: unit * qty,
      ));
    }

    final int itemsTotal =
        lines.fold<int>(0, (int sum, InvoiceLine l) => sum + l.total);

    final int subtotal = moneyValue(docField(order, 'subtotal') ?? itemsTotal);
    final int delivery = moneyValue(docField(order, 'delivery_fee') ?? 0);
    final int total =
        moneyValue(docField(order, 'total_amount') ?? (subtotal + delivery));

    return Invoice(
      orderCode: docText(order, 'order_code', fallback: ''),
      date: orderDate(order),
      customerName: docText(order, 'order_by_name', fallback: ''),
      phone: docText(order, 'order_by_phone', fallback: ''),
      address: docText(order, 'order_by_address', fallback: ''),
      city: docText(order, 'order_by_city', fallback: ''),
      governorate: governorateLabel(docText(order, 'delivery_governorate')),
      paymentMethod: docText(order, 'payment_method', fallback: ''),
      paymentStatus: tr(docText(order, 'payment_status', fallback: '')),
      lines: lines,
      subtotal: subtotal,
      delivery: delivery,
      total: total,
    );
  }

  /// The file name a saved invoice gets: the order code, so two invoices on the
  /// same phone never overwrite each other.
  String get fileName =>
      'ordbek-invoice-${orderCode.isEmpty ? DateTime.now().millisecondsSinceEpoch : orderCode}.pdf';
}
