import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/doc.dart';
import 'package:emart/services/invoice.dart';
import 'package:emart/services/money.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:get/get.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// The invoice: everything about the order on one page, itemised, with the
/// delivery it was charged, and a button that turns it into a PDF the customer
/// keeps or sends on.
class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({Key? key, required this.order}) : super(key: key);

  final Map<String, dynamic> order;

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  bool busy = false;

  Invoice get invoice => Invoice.fromOrder(widget.order);

  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final Uint8List bytes = await buildInvoicePdf(invoice);
      await Printing.sharePdf(bytes: bytes, filename: invoice.fileName);
    } catch (error) {
      if (mounted) {
        VxToast.show(context, msg: tr('The invoice could not be saved'));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Invoice inv = invoice;
    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(Icons.arrow_back_rounded, color: inkColor),
        ),
        title: Text(tr('Invoice'), style: Ordbek.title.copyWith(fontSize: 16)),
      ),
      bottomNavigationBar: SizedBox(
        height: 60,
        child: busy
            ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: brandColor,
                      foregroundColor: onBrand,
                      shape: const RoundedRectangleBorder(
                          borderRadius: Ordbek.pillRadius),
                    ),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: Text(tr('Save the invoice')),
                  ),
                ),
              ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: whiteColor, borderRadius: Ordbek.cardRadius),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                      child: Text('Ordbek',
                          style: Ordbek.title.copyWith(fontSize: 20))),
                  Text(inv.orderCode,
                      style: Ordbek.caption
                          .copyWith(color: fontGrey, fontSize: 12)),
                ],
              ),
              4.heightBox,
              Text(inv.date, style: Ordbek.caption),
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1)),
              _field(tr('Customer'), inv.customerName),
              if (inv.phone.isNotEmpty) _field(tr('Phone'), inv.phone),
              _field(tr('Address'),
                  <String>[inv.address, inv.city, inv.governorate]
                      .where((String s) => s.trim().isNotEmpty)
                      .join(', ')),
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1)),
              // The itemised part.
              for (final InvoiceLine line in inv.lines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(line.title,
                                style: Ordbek.body.copyWith(fontSize: 14)),
                            Text(
                                '${line.qty} × ${money(line.unit)}',
                                style: Ordbek.caption.copyWith(fontSize: 11)),
                          ],
                        ),
                      ),
                      Text(money(line.total),
                          style: Ordbek.body.copyWith(fontSize: 14)),
                    ],
                  ),
                ),
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1)),
              _money(tr('Items'), money(inv.subtotal)),
              _money(tr('Delivery'), money(inv.delivery)),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Expanded(
                      child:
                          Text(tr('Total'), style: Ordbek.title.copyWith(fontSize: 16))),
                  Text(money(inv.total),
                      style: Ordbek.title
                          .copyWith(fontSize: 18, color: brandColor)),
                ],
              ),
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1)),
              _field(tr('Payment'), inv.paymentMethod),
              _field(tr('Payment status'), inv.paymentStatus),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
              width: 110,
              child: Text(label,
                  style: Ordbek.caption.copyWith(color: fontGrey))),
          Expanded(
              child: Text(value, style: Ordbek.body.copyWith(fontSize: 14))),
        ],
      ),
    );
  }

  Widget _money(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: Ordbek.body.copyWith(fontSize: 14))),
          Text(value, style: Ordbek.body.copyWith(fontSize: 14)),
        ],
      ),
    );
  }
}

/// The same invoice as a PDF.
///
/// The page is drawn with Flutter's own text engine and then embedded as an
/// image. The `pdf` package has no Arabic shaping: it lays the words out in
/// the wrong order and drops the glyphs of anything set beside a number, so a
/// page it composed came out unreadable. TextPainter lays Arabic out exactly
/// as the screen does, and a picture of that page is a file the customer can
/// keep and open anywhere.
Future<Uint8List> buildInvoicePdf(Invoice inv) async {
  // Tajawal is bundled, so the page looks the same on any phone.
  for (final String weight in <String>['Regular', 'Bold', 'Medium']) {
    final FontLoader loader = FontLoader('Tajawal')
      ..addFont(rootBundle.load('assets/fonts/Tajawal-$weight.ttf'));
    await loader.load();
  }

  const double width = 1240; // A4 at 150dpi
  const double height = 1754;
  const double margin = 96;
  const double right = width - margin;

  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  canvas.drawRect(const Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFFFFFFF));

  double y = margin;

  void text(String value,
      {double size = 22,
      bool bold = false,
      Color color = const Color(0xFF1B1F22),
      double? x,
      TextAlign align = TextAlign.right,
      double maxWidth = double.infinity}) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: size,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          color: color,
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: align,
    )..layout(maxWidth: maxWidth.isFinite ? maxWidth : width - 2 * margin);
    final double left = x ?? (right - painter.width);
    painter.paint(canvas, Offset(left, y));
    y += painter.height + 6;
  }

  void rule({Color color = const Color(0xFFDDE3E7)}) {
    y += 8;
    canvas.drawRect(Rect.fromLTWH(margin, y, width - 2 * margin, 1.5),
        Paint()..color = color);
    y += 14;
  }

  /// A label on the right and its value on the left, on one line.
  void row(String label, String value) {
    final TextPainter l = TextPainter(
      text: TextSpan(
          text: label,
          style: const TextStyle(
              fontFamily: 'Tajawal', fontSize: 22, color: Color(0xFF6B7A82))),
      textDirection: TextDirection.rtl,
    )..layout();
    final TextPainter v = TextPainter(
      text: TextSpan(
          text: value,
          style: const TextStyle(
              fontFamily: 'Tajawal', fontSize: 22, color: Color(0xFF1B1F22))),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.left,
    )..layout(maxWidth: width - 2 * margin - l.width - 24);
    l.paint(canvas, Offset(right - l.width, y));
    v.paint(canvas, Offset(margin, y));
    y += (l.height > v.height ? l.height : v.height) + 8;
  }

  // Header.
  text('Ordbek', size: 46, bold: true);
  y -= 6;
  text(inv.orderCode, size: 22, color: const Color(0xFF6B7A82));
  text(inv.date, size: 20, color: const Color(0xFF6B7A82));
  rule();

  if (inv.customerName.isNotEmpty) row('العميل', inv.customerName);
  if (inv.phone.isNotEmpty) row('الهاتف', inv.phone);
  final List<String> addressParts = <String>[
    inv.address,
    inv.city,
    inv.governorate == inv.city ? '' : inv.governorate,
  ].where((String s) => s.trim().isNotEmpty).toList();
  if (addressParts.isNotEmpty) row('العنوان', addressParts.join('، '));
  rule();

  // The lines: item on the right, quantity, price, line total on the left.
  final double colQty = right - (width - 2 * margin) * 0.55;
  final double colPrice = right - (width - 2 * margin) * 0.72;
  final double colTotal = margin;

  void cell(String value, double x, {bool bold = false, double size = 21}) {
    final TextPainter p = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: size,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          color: const Color(0xFF1B1F22),
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    p.paint(canvas, Offset(x - p.width, y));
  }

  cell('الصنف', right, bold: true);
  cell('الكمية', colQty, bold: true);
  cell('السعر', colPrice, bold: true);
  cell('الإجمالي', colTotal + 90, bold: true);
  y += 34;
  rule();

  for (final InvoiceLine line in inv.lines) {
    cell(line.title, right);
    cell('${line.qty}', colQty);
    cell(_digits(line.unit), colPrice);
    cell(_digits(line.total), colTotal + 90);
    y += 34;
  }
  rule();

  row('الإجمالي قبل التوصيل', _digits(inv.subtotal));
  row('التوصيل', _digits(inv.delivery));
  rule();
  y += 6;
  row('الإجمالي', _digits(inv.total));
  y += 6;
  rule();

  if (inv.paymentMethod.isNotEmpty) row('طريقة الدفع', inv.paymentMethod);
  if (inv.paymentStatus.isNotEmpty) row('حالة الدفع', inv.paymentStatus);

  text('كل المبالغ بالجنيه المصري', size: 18, color: const Color(0xFF6B7A82));
  text('شكراً لطلبك من Ordbek', size: 18, color: const Color(0xFF6B7A82));

  final ui.Image image = await recorder
      .endRecording()
      .toImage(width.toInt(), height.toInt());
  final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
  final Uint8List bytes = png!.buffer.asUint8List();

  final pw.Document doc = pw.Document();
  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    build: (pw.Context context) => pw.Image(pw.MemoryImage(bytes),
        fit: pw.BoxFit.contain),
  ));
  return doc.save();
}

/// 4,380: thousands separated, no decimals.
String _digits(int value) {
  final String raw = value.abs().toString();
  final StringBuffer out = StringBuffer();
  for (int i = 0; i < raw.length; i++) {
    if (i > 0 && (raw.length - i) % 3 == 0) out.write(',');
    out.write(raw[i]);
  }
  return '${value < 0 ? '-' : ''}$out';
}
