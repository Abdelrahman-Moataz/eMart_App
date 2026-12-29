// Screenshot of the screen the buyer app lands on after the splash, drawn by
// the real widgets (no mockups).

import 'dart:io';

import 'package:emart/main.dart';
import 'package:emart/services/shop_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/preview_data.dart';

Future<void> _loadMaterialIcons() async {
  final File file = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/tmp/fl/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (!file.existsSync()) return;
  final ByteData data = ByteData.view(file.readAsBytesSync().buffer);
  final FontLoader loader = FontLoader('MaterialIcons')..addFont(Future.value(data));
  await loader.load();
}

Future<void> _loadFonts() async {
  for (final String weight in ['Regular', 'Medium', 'Bold']) {
    final File file = File('assets/fonts/Tajawal-$weight.ttf');
    final ByteData data = ByteData.view(file.readAsBytesSync().buffer);
    final FontLoader loader = FontLoader('Tajawal')..addFont(Future.value(data));
    await loader.load();
  }
}

void main() {
  testWidgets('the splash itself', (WidgetTester tester) async {
    debugDisableShadows = false;
    await tester.runAsync(() async {
      await _loadMaterialIcons();
      await _loadFonts();
    });
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 900));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/splash.png'),
    );
    debugDisableShadows = true;
  });

  testWidgets('screen after the splash', (WidgetTester tester) async {
    debugDisableShadows = false;
    ShopApi.featured = () async => previewProducts;
    ShopApi.products = () =>
        Stream<List<Map<String, dynamic>>>.value(previewProducts);

    await tester.runAsync(() async {
      await _loadMaterialIcons();
      await _loadFonts();
    });
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(const MyApp());

    // Past the three-second splash and its route transition.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 800));
    });
    await tester.pump(const Duration(milliseconds: 300));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/after_splash.png'),
    );
    debugDisableShadows = true;
  });
}
