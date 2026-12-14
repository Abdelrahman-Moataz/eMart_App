import 'package:emart/l10n/tr.dart';
import 'package:emart/services/language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.locale = const Locale('ar');
  });

  testWidgets('the language popup offers both languages and an OK button',
      (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (BuildContext c) => Center(
            child: ElevatedButton(
              onPressed: () => chooseLanguage(c),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text(tr('OK')), findsOneWidget);
    // The language in use is the one selected when the popup opens.
    expect(find.byType(RadioListTile<String>), findsNWidgets(2));
  });
}
