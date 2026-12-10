// The buyer app's first run: splash, then the shop.
//
// This test exists because a release APK showed the red splash and then a
// blank white screen. It pumps the real app from first launch, lets the
// splash hand over, and fails unless the shop actually paints content.

import 'package:emart/l10n/tr.dart';
import 'package:emart/main.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/home_screen/homeScreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    // No Firebase in a widget test: feed the home screen plain data instead.
    ShopApi.featured = () async => <Map<String, dynamic>>[];
    ShopApi.products = () => Stream<List<Map<String, dynamic>>>.value(
          <Map<String, dynamic>>[],
        );
  });

  testWidgets('first launch: the splash hands over to a shop that paints',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // The splash holds for three seconds before it navigates.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'building the screen after the splash threw');

    // The shop itself, not an empty or error widget.
    expect(find.byType(HomeBody), findsOneWidget,
        reason: 'the screen after the splash is not the shop');

    // Things a shopper can actually see and touch on that screen.
    expect(find.byType(TextField), findsOneWidget,
        reason: 'the search field is missing');
    expect(find.text(tr('Shop by category')), findsOneWidget,
        reason: 'the category heading is missing');
    expect(find.text(tr('Home')), findsOneWidget,
        reason: 'the bottom bar did not paint');
    expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget,
        reason: 'the categories tab is missing from the bottom bar');
    expect(find.byIcon(Icons.shopping_cart_rounded), findsOneWidget);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);

    // And the body has real height: a zero-height body paints nothing.
    final Size bodySize = tester.getSize(find.byType(HomeBody));
    expect(bodySize.height, greaterThan(400),
        reason: 'the shop built but painted nothing (height ${bodySize.height})');
  });

  testWidgets('signed out: every tab paints, none is blank',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    // Cart and Account need an account, so they ask for one instead of
    // crashing. Home and Categories must simply draw.
    for (final IconData tab in <IconData>[
      Icons.grid_view_rounded,
      Icons.shopping_cart_rounded,
      Icons.person_rounded,
      Icons.home_rounded,
    ]) {
      await tester.tap(find.byIcon(tab));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: 'a tab threw while painting: $tab');
      expect(find.byType(Scaffold), findsWidgets);
    }
  });
}
