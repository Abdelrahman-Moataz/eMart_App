// Every auth failure: the exact sentence a person sees, in the banner, and the
// show/hide control on password fields.
//
// Firebase's raw text ("firebase_auth/invalid-login-credentials An internal
// error has occurred [ INVALID_LOGIN_CREDENTIALS ]") must never reach a screen,
// so each code is mapped and then drawn to check what actually appears. A code
// nobody has mapped yet must still name itself, so a screenshot identifies the
// cause instead of showing "something went wrong".

import 'package:emart/services/auth_errors.dart';
import 'package:emart/widgets_common/auth_error_banner.dart';
import 'package:emart/widgets_common/custom_textfield.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

const String _wrong =
    'Wrong email or password. Tap "Forgot password" to reset it.';
const String _noAccount =
    'No account with this email. Tap "Sign up" to create one.';
const String _emailTaken = 'This email is already registered. Sign in instead.';
const String _emailTakenOther =
    'This email is already registered a different way. Sign in the way you did before.';
const String _weak = 'Password must be at least 6 characters.';
const String _missingPassword = 'Type your password to continue.';
const String _missingEmail = 'Type your email to continue.';
const String _invalidEmail =
    'That email address is not valid. Check it and try again.';
const String _disabled = 'This account is disabled. Contact the shop for help.';
const String _tooMany = 'Too many attempts. Wait a minute and try again.';
const String _network =
    'The connection failed, not your details. Check your internet and try again.';
const String _signInAgain = 'Please sign in again to continue.';
const String _unavailable =
    'Signing in is not available right now. Please try again later.';
const String _noMethod = 'That sign-in method is not available for this account.';
const String _badCode = 'That code is not right. Check it and try again.';
const String _secondStep =
    'This account needs a second step to sign in. Contact the shop for help.';

/// Each group: the codes Firebase can return, and the one sentence they share.
const Map<String, List<String>> _codesBySentence = <String, List<String>>{
  _wrong: <String>[
    'invalid-credential',
    'invalid-login-credentials',
    'wrong-password',
  ],
  _noAccount: <String>['user-not-found'],
  _emailTaken: <String>['email-already-in-use', 'credential-already-in-use'],
  _emailTakenOther: <String>[
    'account-exists-with-different-credential',
    'provider-already-linked',
  ],
  _weak: <String>['weak-password'],
  _missingPassword: <String>['missing-password'],
  _missingEmail: <String>['missing-email'],
  _invalidEmail: <String>['invalid-email', 'invalid-recipient-email'],
  _disabled: <String>['user-disabled'],
  _tooMany: <String>[
    'too-many-requests',
    'quota-exceeded',
    'captcha-check-failed',
  ],
  _network: <String>['network-request-failed'],
  _signInAgain: <String>[
    'requires-recent-login',
    'user-token-expired',
    'invalid-user-token',
  ],
  _unavailable: <String>[
    'operation-not-allowed',
    'admin-restricted-operation',
    'app-not-authorized',
    'invalid-api-key',
    'api-key-not-valid',
    'internal-error',
    'unauthorized-continue-uri',
  ],
  _noMethod: <String>['no-such-provider', 'unsupported-first-factor'],
  _badCode: <String>[
    'invalid-verification-code',
    'invalid-verification-id',
    'missing-verification-code',
    'missing-verification-id',
    'code-expired',
    'second-factor-invalid-code',
    'invalid-action-code',
    'expired-action-code',
    'invalid-custom-token',
    'custom-token-mismatch',
  ],
  _secondStep: <String>[
    'multi-factor-auth-required',
    'second-factor-required',
    'missing-multi-factor-session',
    'invalid-multi-factor-session',
    'multi-factor-info-not-found',
  ],
};

/// A failure that carries a code, the way the auth layer reports one. It is not
/// Firebase's type any more: the codes are still what the screens are given, so
/// the tests keep naming them.
class _AuthError implements Exception {
  _AuthError(this.code);

  final String code;

  @override
  String toString() => 'AuthException: $code';
}

void main() {
  _codesBySentence.forEach((String sentence, List<String> codes) {
    for (final String code in codes) {
      testWidgets('$code shows its own sentence', (WidgetTester tester) async {
        final String message =
            friendlyAuthError(_AuthError(code));
        expect(message, sentence);
        // The raw code is nowhere in what the screen is given.
        expect(message.contains('firebase_auth'), isFalse);
        expect(message.contains(code), isFalse);

        await tester.pumpWidget(_wrap(AuthErrorBanner(message: message)));
        await tester.pump();
        expect(find.text(sentence), findsOneWidget);
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
      });
    }
  });

  testWidgets('a code nobody mapped says so without leaking the code',
      (WidgetTester tester) async {
    final String message = friendlyAuthError(_AuthError('brand-new-code'));
    expect(message, 'Something unexpected happened');
    // The exception object itself is never shown.
    expect(message.contains('AuthException'), isFalse);
    expect(message.contains('An internal error'), isFalse);

    await tester.pumpWidget(_wrap(AuthErrorBanner(message: message)));
    await tester.pump();
    expect(find.text('Something unexpected happened'), findsOneWidget);
  });

  testWidgets('a prefixed code is read as the code it names',
      (WidgetTester tester) async {
    // Some SDK versions hand back the prefixed form; it must not become an
    // unknown code.
    expect(
        friendlyAuthError(_AuthError('auth/invalid-credential')),
        _wrong);
    expect(
        friendlyAuthError(
            _AuthError('firebase_auth/wrong-password')),
        _wrong);
  });

  testWidgets('a non-Firebase failure still finds the code in its text',
      (WidgetTester tester) async {
    // What a platform exception from the native side looks like.
    final String message = friendlyAuthError(PlatformException(
      code: 'firebase_auth',
      message:
          'An internal error has occurred [ INVALID_LOGIN_CREDENTIALS ]',
    ));
    expect(message, _wrong);
  });

  testWidgets('an unknown failure with no code stays short',
      (WidgetTester tester) async {
    final String message = friendlyAuthError(StateError('socket closed'));
    expect(message, 'Something unexpected happened');
    expect(message.contains('socket'), isFalse);
  });

  testWidgets('no error draws nothing', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(const AuthErrorBanner(message: null)));
    expect(find.byIcon(Icons.error_outline), findsNothing);
    expect(find.byType(Container), findsNothing);
  });

  testWidgets('password field hides, shows, and hides again',
      (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(customTextField(
        title: 'Password',
        hint: 'hint',
        controller: TextEditingController(),
        isPass: true)));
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
        title: 'Email',
        hint: 'hint',
        controller: TextEditingController(),
        isPass: false)));
    expect(find.byKey(const Key('password-visibility-toggle')), findsNothing);
  });
}
