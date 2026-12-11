// A release build paints nothing where a widget threw. The guard turns that
// into a readable error screen with the exception and a restart button.

import 'package:emart/app_guard.dart';
import 'package:emart/l10n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Explodes extends StatelessWidget {
  const _Explodes({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    throw StateError('injected startup failure');
  }
}

void main() {
  late ErrorWidgetBuilder original;

  setUp(() {
    original = ErrorWidget.builder;
  });

  testWidgets('a thrown exception draws the error screen, not a blank one',
      (WidgetTester tester) async {
    installAppGuard();

    await tester.pumpWidget(const MaterialApp(home: _Explodes()));
    await tester.pump();

    expect(tester.takeException(), isA<StateError>());
    expect(find.text(tr('Something went wrong')), findsOneWidget);
    expect(find.text(tr('Restart')), findsOneWidget);
    expect(find.textContaining('injected startup failure'), findsOneWidget);

    // The framework checks this at the end of the test body.
    ErrorWidget.builder = original;
  });

  testWidgets('the error screen itself is readable',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: AppErrorScreen(detail: 'FirebaseException: no app'),
    ));
    await tester.pump();

    expect(find.text(tr('Crash')), findsOneWidget);
    expect(find.textContaining('FirebaseException'), findsOneWidget);
  });
}
