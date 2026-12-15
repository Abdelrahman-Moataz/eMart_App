import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:emart/consts/consts.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/services/invoice.dart';
import 'package:emart/views/order_screen/invoice_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Future<void> _fonts() async {
  final Directory dir = Directory(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/flutter'}/bin/cache/artifacts/material_fonts');
  final File icons = File('${dir.path}/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final FontLoader l = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await l.load();
  }
  for (final String w in <String>['Regular', 'Bold', 'Medium']) {
    final File f = File('assets/fonts/Tajawal-$w.ttf');
    if (!f.existsSync()) continue;
    final FontLoader l = FontLoader('Tajawal')
      ..addFont(Future<ByteData>.value(ByteData.view(f.readAsBytesSync().buffer)));
    await l.load();
  }
}

void main() {
  testWidgets('the invoice screen shows the whole order', (tester) async {
    Get.testMode = true;
    Get.updateLocale(const Locale('ar'));
    await tester.runAsync(_fonts);
    final GlobalKey key = GlobalKey();
    await tester.binding.setSurfaceSize(const Size(412, 900));
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: Ordbek.theme(Brightness.light),
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: RepaintBoundary(
        key: key,
        child: InvoiceScreen(order: <String, dynamic>{
          'order_code': 'EM-261215-4821',
          'order_date': '2026-12-15T09:30:00Z',
          'order_by_name': 'نور عبد الرحمن',
          'order_by_phone': '01012345678',
          'order_by_address': '١٢ شارع النيل، المعادي',
          'order_by_city': 'القاهرة',
          'delivery_governorate': 'cairo',
          'subtotal': 4340,
          'delivery_fee': 40,
          'total_amount': '4380',
          'payment_method': 'الدفع عند الاستلام',
          'payment_status': 'unpaid',
          'orders': <dynamic>[
            <String, dynamic>{'title': 'سماعات لاسلكية', 'qty': 2, 'tPrice': '1299'},
            <String, dynamic>{'title': 'هارد SSD ١ تيرا', 'qty': 1, 'tPrice': '1742'},
          ],
        }),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ordbek'), findsOneWidget);
    expect(find.text('4,380 ج.م'), findsOneWidget);

    if (!Directory('/downloads').existsSync()) return;

    // The file the customer would get, written out so the layout can be looked
    // at as a PDF and not only as a screen.
    await tester.runAsync(() async {
      final Uint8List pdf = await buildInvoicePdf(
          Invoice.fromOrder(<String, dynamic>{
        'order_code': 'EM-261215-4821',
        'order_date': '2026-12-15T09:30:00Z',
        'order_by_name': 'نور عبد الرحمن',
        'order_by_phone': '01012345678',
        'order_by_address': '١٢ شارع النيل، المعادي',
        'order_by_city': 'القاهرة',
        'delivery_governorate': 'cairo',
        'subtotal': 4340,
        'delivery_fee': 40,
        'total_amount': '4380',
        'payment_method': 'الدفع عند الاستلام',
        'payment_status': 'unpaid',
        'orders': <dynamic>[
          <String, dynamic>{'title': 'سماعات لاسلكية', 'qty': 2, 'tPrice': '1299'},
          <String, dynamic>{'title': 'هارد SSD ١ تيرا', 'qty': 1, 'tPrice': '1742'},
        ],
      }));
      File('/downloads/invoice-sample.pdf').writeAsBytesSync(pdf, flush: true);
    });
    final RenderRepaintBoundary boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final ui.Image image = await boundary.toImage(pixelRatio: 2);
      final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/invoice-screen.png')
          .writeAsBytesSync(png!.buffer.asUint8List(), flush: true);
    });
  });
}
