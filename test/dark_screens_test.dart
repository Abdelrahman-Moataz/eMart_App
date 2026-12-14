// The same screens in dark, drawn by the real widgets.
//
// These are the screenshots the shop asked to see before dark mode ships. The
// brightness comes from the same switch the app reads, so what is in these
// pictures is what the phone will show.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:emart/consts/consts.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/category_screen/category_screen.dart';
import 'package:emart/views/profile_screen/profile_screen.dart';
import 'package:emart/widgets_common/bg_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Future<void> _loadMaterialIcons() async {
  final Directory dir = Directory(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/home/sandbox/flutter'}/bin/cache/artifacts/material_fonts');
  final File file = File('${dir.path}/MaterialIcons-Regular.otf');
  if (!file.existsSync()) return;
  final FontLoader loader = FontLoader('MaterialIcons')
    ..addFont(Future<ByteData>.value(ByteData.view(file.readAsBytesSync().buffer)));
  await loader.load();
}

Future<void> _loadFonts() async {
  for (final String weight in <String>['Regular', 'Medium', 'Bold']) {
    final File file = File('assets/fonts/Tajawal-$weight.ttf');
    if (!file.existsSync()) continue;
    final FontLoader loader = FontLoader('Tajawal')
      ..addFont(Future<ByteData>.value(ByteData.view(file.readAsBytesSync().buffer)));
    await loader.load();
  }
}

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: Ordbek.theme(Brightness.dark),
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    );

Future<void> _shoot(WidgetTester tester, Widget screen, String name) async {
  final GlobalKey key = GlobalKey();
  await tester.binding.setSurfaceSize(const Size(412, 915));
  await tester.pumpWidget(_wrap(RepaintBoundary(key: key, child: screen)));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });
  await tester.pump(const Duration(milliseconds: 300));
  if (!Directory('/downloads').existsSync()) return;
  final RenderRepaintBoundary boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final ui.Image image = await boundary.toImage(pixelRatio: 2);
    final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('/downloads/dark-$name.png')
        .writeAsBytesSync(png!.buffer.asUint8List(), flush: true);
  });
}

void main() {
  setUp(() {
    ordbekBrightness = Brightness.dark;
    Get.testMode = true;
  });
  tearDown(() {
    ordbekBrightness = Brightness.light;
  });

  testWidgets('account screen in dark', (WidgetTester tester) async {
    await tester.runAsync(_loadMaterialIcons);
    await tester.runAsync(_loadFonts);
    await _shoot(
      tester,
      bgWidget(ProfileBody(
        name: 'نور عبد الرحمن',
        email: 'nour@example.com',
        imageUrl: '',
        counts: const <int>[2, 5, 3],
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
      )),
      'profile',
    );
    expect(find.text('نور عبد الرحمن'), findsOneWidget);
  });

  testWidgets('sections screen in dark', (WidgetTester tester) async {
    await tester.runAsync(_loadMaterialIcons);
    await tester.runAsync(_loadFonts);
    await _shoot(tester, const CategoryScreen(), 'sections');
    expect(find.byType(CategoryScreen), findsOneWidget);
  });
}
