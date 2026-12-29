import 'dart:io';
import 'dart:typed_data';

import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/home_screen/homeScreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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

Widget _app() {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: Ordbek.theme(),
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: const HomeBody(
      featured: previewProducts,
      products: previewProducts,
      greeting: 'نور',
      interactive: false,
    ),
  );
}

void main() {
  tearDown(() {
    debugDisableShadows = true;
  });

  testWidgets('home screen top', (WidgetTester tester) async {
    debugDisableShadows = false;
    await tester.runAsync(() async {
      await _loadMaterialIcons();
      await _loadFonts();
    });
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(_app());
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_top.png'),
    );
    debugDisableShadows = true;
  });

  testWidgets('home screen tall', (WidgetTester tester) async {
    debugDisableShadows = false;
    await tester.runAsync(() async {
      await _loadMaterialIcons();
      await _loadFonts();
    });
    await tester.binding.setSurfaceSize(const Size(412, 1500));
    await tester.pumpWidget(_app());
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_tall.png'),
    );
    debugDisableShadows = true;
  });
}
