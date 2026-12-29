import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:emart/consts/consts.dart';
import 'package:emart/views/order_screen/components/order_status_timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> loadFont(String family, List<String> paths) async {
  final FontLoader loader = FontLoader(family);
  for (final String p in paths) {
    final Uint8List bytes = File(p).readAsBytesSync();
    loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  testWidgets('the order stages draw as a timeline and settle', (tester) async {
    // Fonts are loaded inside runAsync: the loader reads real files, and the
    // engine answers with a system-fonts relayout. Outside a real async zone
    // that relayout can land after the tree is torn down, and the framework
    // then fails the test for a callback left behind.
    await tester.runAsync(() async {
      final Directory material = Directory(
          '${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/flutter'}/bin/cache/artifacts/material_fonts');
      if (material.existsSync()) {
        await loadFont('MaterialIcons', <String>[
          '${material.path}/MaterialIcons-Regular.otf',
        ]);
      }
      await loadFont('Tajawal', <String>[
        'assets/fonts/Tajawal-Regular.ttf',
        'assets/fonts/Tajawal-Bold.ttf',
        'assets/fonts/Tajawal-Medium.ttf',
      ]);
    });

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: whiteColor,
        body: Center(
          child: RepaintBoundary(
            key: key,
            child: Container(
              width: 320,
              color: whiteColor,
              padding: const EdgeInsets.all(16),
              child: DefaultTextStyle(
                style: const TextStyle(fontFamily: 'Tajawal'),
                child: const OrderStatusTimeline(stages: <OrderStage>[
                  OrderStage(
                      title: 'Placed',
                      icon: Icons.receipt_long_rounded,
                      done: true),
                  OrderStage(
                      title: 'Confirmed',
                      icon: Icons.thumb_up_alt_rounded,
                      done: true),
                  OrderStage(
                      title: 'On delivery',
                      icon: Icons.local_shipping_rounded,
                      done: false,
                      current: true),
                  OrderStage(
                      title: 'Delivered',
                      icon: Icons.done_all_rounded,
                      done: false),
                ]),
              ),
            ),
          ),
        ),
      ),
    ));
    // Let every one-shot animation finish: the screen has to settle.
    await tester.pumpAndSettle();

    expect(find.text('Placed'), findsOneWidget);
    expect(find.text('On delivery'), findsOneWidget);
    expect(find.byIcon(Icons.done), findsNWidgets(2));

    final RenderRepaintBoundary boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    // The screenshot is for this machine only; a build runner has no
    // /downloads, and a missing folder must not fail the build.
    if (!Directory('/downloads').existsSync()) return;
    await tester.runAsync(() async {
      final ui.Image image = await boundary.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/order-status.png')
          .writeAsBytesSync(png!.buffer.asUint8List(), flush: true);
    });
  });
}
