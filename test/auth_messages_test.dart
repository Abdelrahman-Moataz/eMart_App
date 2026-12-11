// Every auth failure: the exact sentence a person sees, in the banner, and the
// show/hide control on password fields.
//
// Firebase's raw text ("firebase_auth/invalid-login-credentials An internal
// error has occurred [ INVALID_LOGIN_CREDENTIALS ]") must never reach a screen,
// so each code is mapped and then drawn to check what actually appears.

import 'package:emart/services/auth_errors.dart';
import 'package:emart/widgets_common/auth_error_banner.dart';
import 'package:emart/widgets_common/custom_textfield.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  const Map<String, String> expected = <String, String>{
    'invalid-credential':
        'Wrong email or password. Tap "Forgot password" to reset it.',
    'invalid-login-credentials':
        'Wrong email or password. Tap "Forgot password" to reset it.',
    'wrong-password':
        'Wrong email or password. Tap "Forgot password" to reset it.',
    'user-not-found': 'No account with this email. Tap "Sign up" to create one.',
    'email-already-in-use': 'This email is already registered. Sign in instead.',
    'weak-password': 'Password must be at least 6 characters.',
    'invalid-email': 'That email address is not valid. Check it and try again.',
    'too-many-requests': 'Too many attempts. Wait a minute and try again.',
    'network-request-failed':
        'The connection failed, not your details. Check your internet and try again.',
    'user-disabled': 'This account is disabled. Contact the shop for help.',
    'requires-recent-login': 'Please sign in again to continue.',
    'operation-not-allowed':
        'Signing in is not available right now. Please try again later.',
    'unmapped-code': 'Something went wrong. Please try again.',
  };

  expected.forEach((String code, String sentence) {
    testWidgets('$code shows its own sentence', (WidgetTester tester) async {
      final String message =
          friendlyAuthError(FirebaseAuthException(code: code));
      expect(message, sentence);
      // The raw code is nowhere in what the screen is given.
      expect(message.contains('firebase_auth'), isFalse);
      expect(message.contains(code), isFalse);

      await tester.pumpWidget(_wrap(AuthErrorBanner(message: message)));
      await tester.pump();
      expect(find.text(sentence), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });
  });

  testWidgets('no error draws nothing', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(const AuthErrorBanner(message: null)));
    expect(find.byIcon(Icons.error_outline), findsNothing);
    expect(find.byType(Container), findsNothing);
  });

  testWidgets('password field hides, shows, and hides again',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(customTextField(
        title: 'Password', hint: 'hint', controller: TextEditingController(), isPass: true)));
    expect(find.byKey(const Key('password-visibility-toggle')), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);

    TextField field() => tester.widget<TextField>(find.byType(TextField));
    expect(field().obscureText, isTrue);

    await tester.tap(find.byKey(const Key('password-visibility-toggle')));
    await tester.pump();
    expect(find.byIcon(Icons.visibility), findsOneWidget);
    expect(field().obscureText, isFalse);

    await tester.tap(find.byKey(const Key('password-visibility-toggle')));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    expect(field().obscureText, isTrue);
  });

  testWidgets('a plain field has no eye control', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(customTextField(
        title: 'Email', hint: 'hint', controller: TextEditingController(), isPass: false)));
    expect(find.byKey(const Key('password-visibility-toggle')), findsNothing);
  });
}
