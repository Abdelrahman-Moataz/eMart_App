// The app's dates inside the real app, with the localization delegates loaded.
//
// This is the regression test for the crash on the phone: "Unsupported
// operation: Cannot modify unmodifiable map". Calling intl's
// initializeDateFormatting() in main() leaves intl holding a const patterns
// map, and flutter_localizations then writes the app locale's data into it
// while the first screen builds, which throws and takes the whole app down.
// This file must not call initializeDateFormatting itself - the delegates are
// the only thing that sets intl's data in the app.

import 'package:emart/services/dates.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Widget _app(Widget child) => GetMaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    );

void main() {
  setUp(() {
    Get.testMode = true;
  });

  testWidgets('the app builds and formats dates in Arabic without throwing',
      (WidgetTester tester) async {
    final DateTime when = DateTime(2026, 12, 11, 15, 45);
    await tester.pumpWidget(_app(Scaffold(
      body: Builder(builder: (BuildContext context) {
        return Column(
          children: <Widget>[
            Text(formatLongDate(when)),
            Text(formatDate(when)),
            Text(formatTime(when)),
            Text(formatWeekdayShort(when)),
          ],
        );
      }),
    )));
    await tester.pump(const Duration(milliseconds: 300));

    // The crash the phone showed came from the localization delegate's load.
    expect(tester.takeException(), isNull);
    expect(find.text('الجمعة، 11 ديسمبر 2026'), findsOneWidget);
    expect(find.text('11 ديسمبر 2026'), findsOneWidget);
    expect(find.text('3:45 م'), findsOneWidget);
  });

  testWidgets('a date the database cannot express still draws nothing',
      (WidgetTester tester) async {
    await tester.pumpWidget(_app(Scaffold(
      body: Builder(builder: (BuildContext context) {
        return Column(
          children: <Widget>[
            Text('a:${formatDate(null)}'),
            Text('b:${formatDate('nonsense')}'),
            Text('c:${formatLongDate(<String, dynamic>{})}'),
          ],
        );
      }),
    )));
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('a:'), findsOneWidget);
    expect(find.text('b:'), findsOneWidget);
    expect(find.text('c:'), findsOneWidget);
  });
}
