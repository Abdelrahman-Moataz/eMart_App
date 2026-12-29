// The three states the shop can be in before it shows products.
//
// They are drawn to look nothing alike, so a photo of a phone says which one
// it is stuck on: grey skeletons with a "loading" pill, an amber hourglass
// with a "timeout" pill, or a red box carrying the error text.

import 'dart:async';
import 'dart:io';

import 'package:emart/l10n/tr.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/home_screen/homeScreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadFonts() async {
  final File icons = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? '/tmp/fl/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final ByteData data = ByteData.view(icons.readAsBytesSync().buffer);
    await (FontLoader('MaterialIcons')..addFont(Future.value(data))).load();
  }
  for (final String weight in ['Regular', 'Medium', 'Bold']) {
    final File file = File('assets/fonts/Tajawal-$weight.ttf');
    final ByteData data = ByteData.view(file.readAsBytesSync().buffer);
    await (FontLoader('Tajawal')..addFont(Future.value(data))).load();
  }
}

Widget _wrap(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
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
  setUp(() {
    ShopApi.featured = () async => <Map<String, dynamic>>[];
    debugDisableShadows = true;
  });

  testWidgets('loading: skeletons and a loading pill', (WidgetTester tester) async {
    ShopApi.products = () =>
        Stream<List<Map<String, dynamic>>>.fromFuture(Completer<List<Map<String, dynamic>>>().future);

    await tester.pumpWidget(_wrap(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text(tr('Loading the shop')), findsOneWidget);
    expect(find.text(tr('The shop could not load')), findsNothing);
    expect(find.text(tr('Still waiting for the shop')), findsNothing);
  });

  testWidgets('timeout: amber hourglass after ten seconds',
      (WidgetTester tester) async {
    ShopApi.products = () =>
        Stream<List<Map<String, dynamic>>>.fromFuture(Completer<List<Map<String, dynamic>>>().future);

    await tester.pumpWidget(_wrap(const HomeScreen()));
    await tester.pump(const Duration(seconds: 11));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text(tr('Still waiting for the shop')), findsOneWidget);
    expect(find.text(tr('Timeout')), findsOneWidget);
    expect(find.byIcon(Icons.hourglass_bottom_rounded), findsOneWidget);
    expect(find.text(tr('Try again')), findsOneWidget);
  });

  testWidgets('error: the failure text and a retry', (WidgetTester tester) async {
    ShopApi.products = () => Stream<List<Map<String, dynamic>>>.error(
        Exception('PERMISSION_DENIED: Missing or insufficient permissions.'));

    await tester.pumpWidget(_wrap(const HomeScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text(tr('The shop could not load')), findsOneWidget);
    expect(find.text(tr('Error')), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    expect(find.textContaining('PERMISSION_DENIED'), findsOneWidget);
  });

  testWidgets('screenshots of all three', (WidgetTester tester) async {
    debugDisableShadows = false;
    await tester.runAsync(_loadFonts);
    await tester.binding.setSurfaceSize(const Size(412, 800));

    ShopApi.products = () =>
        Stream<List<Map<String, dynamic>>>.fromFuture(Completer<List<Map<String, dynamic>>>().future);
    await tester.pumpWidget(_wrap(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/state_loading.png'));

    await tester.pump(const Duration(seconds: 11));
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/state_timeout.png'));

    ShopApi.products = () => Stream<List<Map<String, dynamic>>>.error(
        Exception('PERMISSION_DENIED: Missing or insufficient permissions.'));
    await tester.pumpWidget(_wrap(const HomeScreen(key: ValueKey('error'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/state_error.png'));

    debugDisableShadows = true;
  });
}
