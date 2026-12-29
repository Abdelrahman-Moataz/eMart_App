// Screenshots drawn by the real widgets from the live demo catalogue.
//
// The fixture is a copy of the products the demo shop actually holds, so the
// picture shows what a shopper sees, not a mock-up.

import 'dart:convert';
import 'dart:io';

import 'package:emart/theme/ordbek.dart';
import 'package:emart/widgets_common/bg_widget.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/category_screen/category_screen.dart';
import 'package:emart/views/home_screen/homeScreen.dart';
import 'package:emart/views/profile_screen/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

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

List<Map<String, dynamic>> _catalogue() {
  final List<dynamic> raw =
      jsonDecode(File('test/fixtures/catalogue.json').readAsStringSync());
  return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
}

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: Ordbek.theme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    );

void main() {
  tearDown(() {
    debugDisableShadows = true;
  });

  testWidgets('shop full of products', (WidgetTester tester) async {
    debugDisableShadows = false;
    Get.updateLocale(const Locale('ar'));
    final List<Map<String, dynamic>> all = _catalogue();
    final List<Map<String, dynamic>> featured =
        all.where((p) => p['is_featured'] == true).toList();

    await tester.runAsync(() async {
      await _loadMaterialIcons();
      await _loadFonts();
    });
    await tester.binding.setSurfaceSize(const Size(412, 1500));
    await tester.pumpWidget(_wrap(HomeBody(
      featured: featured,
      products: all,
      greeting: 'نور',
      interactive: false,
    )));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 900));
    });
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/shop_full.png'),
    );
    debugDisableShadows = true;
  });

  testWidgets('categories tab', (WidgetTester tester) async {
    debugDisableShadows = false;
    Get.updateLocale(const Locale('ar'));
    final List<Map<String, dynamic>> all = _catalogue();
    ShopApi.products = () =>
        Stream<List<Map<String, dynamic>>>.value(all);

    await tester.runAsync(() async {
      await _loadMaterialIcons();
      await _loadFonts();
    });
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(_wrap(const CategoryScreen()));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/categories.png'),
    );
    debugDisableShadows = true;
  });

  testWidgets('account screen', (WidgetTester tester) async {
    debugDisableShadows = false;
    Get.updateLocale(const Locale('ar'));
    await tester.runAsync(() async {
      await _loadMaterialIcons();
      await _loadFonts();
    });
    await tester.binding.setSurfaceSize(const Size(412, 915));
    await tester.pumpWidget(_wrap(bgWidget(ProfileBody(
      name: 'نور عبد الرحمن',
      email: 'nour@example.com',
      imageUrl: '',
      counts: const [2, 5, 3],
      onLogout: () {},
      onLanguage: () {},
      onAppearance: () {},
      onNotifications: () {},
      onOrders: () {},
      onWishlist: () {},
      onMessages: () {},
      onChangePicture: () {},
      onChangeName: () {},
      onChangePassword: () {},
    ))));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/profile.png'),
    );
    debugDisableShadows = true;
  });
}
