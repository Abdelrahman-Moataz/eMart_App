import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emart/l10n/tr.dart';

void main() {
  test('the Arabic map covers the interface and maps real copy', () {
    expect(arStrings.length, greaterThan(150));
    expect(arStrings['Add to cart'], 'أضف إلى السلة');
    expect(arStrings['Cash on Delivery'], 'الدفع عند الاستلام');
    expect(arStrings['Orders'], 'الطلبات');
  });

  testWidgets('an Arabic app resolves to right-to-left', (tester) async {
    late TextDirection direction;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(builder: (context) {
        direction = Directionality.of(context);
        return const SizedBox();
      }),
    ));
    expect(direction, TextDirection.rtl);
  });
}
