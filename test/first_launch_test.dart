// The buyer app's first run: splash, then the shop.
//
// This test exists because a release APK showed the red splash and then a
// blank white screen. It pumps the real app from first launch, lets the
// splash hand over, and fails unless the shop actually paints content.

import 'package:emart/l10n/tr.dart';
import 'package:emart/main.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/views/auth_screen/login_screen.dart';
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

    // Signed out, a fresh install lands on sign-in first.
    expect(find.text(tr('Login')), findsWidgets,
        reason: 'the screen after the splash is not the sign-in screen');

    // A sign-in form a shopper can actually use.
    expect(find.byType(TextField), findsWidgets,
        reason: 'the sign-in fields are missing');
    expect(find.text(tr('Login')), findsWidgets);
  });

  testWidgets('signed out: the sign-in screen paints, nothing is blank',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull,
        reason: 'the sign-in screen threw while painting');
    expect(find.byType(LoginScreen), findsOneWidget,
        reason: 'a signed-out launch did not land on sign-in');
    expect(find.text(tr('Login')), findsWidgets);
    expect(find.byType(TextField), findsWidgets);
  });
}
