import 'package:emart/services/language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the language screen paints both choices', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LanguageScreen()));
    await tester.pumpAndSettle();
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget,
        reason: 'the language in use should be marked');
  });
}
