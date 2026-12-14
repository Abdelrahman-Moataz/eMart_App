// The "Forgot password" sheet: what it says, what it sends, and that it never
// answers differently for an address that has no account.

import 'package:emart/services/auth_errors.dart';
import 'package:emart/widgets_common/password_reset_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _opener(Future<String?> Function(String email) sender,
    {String initialEmail = ''}) {
  return MaterialApp(
    home: Builder(
      builder: (BuildContext context) => Scaffold(
        body: TextButton(
          onPressed: () => showDialog<bool>(
            context: context,
            builder: (_) =>
                PasswordResetDialog(sender: sender, initialEmail: initialEmail),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
}

/// A failure that carries a code, the way the auth layer reports one.
class _AuthError implements Exception {
  _AuthError(this.code);

  final String code;

  @override
  String toString() => 'AuthException: $code';
}

void main() {
  test('an address with no account is answered as sent', () {
    expect(passwordResetError(_AuthError( 'user-not-found')),
        isNull);
    expect(
        passwordResetError(_AuthError( 'auth/user-not-found')),
        isNull);
    expect(passwordResetError('PlatformException(user-not-found)'), isNull);
  });

  test('a real failure keeps its own sentence', () {
    expect(passwordResetError(_AuthError( 'invalid-email')),
        'That email address is not valid. Check it and try again.');
    expect(passwordResetError(_AuthError( 'too-many-requests')),
        'Too many attempts. Wait a minute and try again.');
    expect(
        passwordResetError(
            _AuthError( 'network-request-failed')),
        'The connection failed, not your details. Check your internet and try again.');
  });

  test('a code nobody mapped says so without leaking the code', () {
    expect(passwordResetError(_AuthError('brand-new')),
        'Something unexpected happened');
  });

  test('the confirmation never says whether the address exists', () {
    final String sent = AuthMessages.resetSent().toLowerCase();
    expect(sent, contains('if there is an account'));
    expect(sent.contains('no account'), isFalse);
    expect(sent.contains('not found'), isFalse);
  });

  testWidgets('the sheet sends the typed address and closes when it is sent',
      (WidgetTester tester) async {
    String? asked;
    await tester.pumpWidget(_opener(
      (String email) async {
        asked = email;
        return null;
      },
      initialEmail: ' buyer@shopdemo.app ',
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reset-email-field')), findsOneWidget);

    await tester.tap(find.byKey(const Key('reset-send')));
    await tester.pumpAndSettle();

    expect(asked, 'buyer@shopdemo.app');
    expect(find.byKey(const Key('reset-email-field')), findsNothing);
  });

  testWidgets('a failure stays on the sheet in one sentence',
      (WidgetTester tester) async {
    await tester.pumpWidget(_opener((String email) async =>
        'That email address is not valid. Check it and try again.'));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reset-send')));
    await tester.pumpAndSettle();

    expect(find.text('That email address is not valid. Check it and try again.'),
        findsOneWidget);
    expect(find.byKey(const Key('reset-email-field')), findsOneWidget);
  });

  testWidgets('an empty address is refused in words', (WidgetTester tester) async {
    await tester.pumpWidget(_opener((String email) async =>
        email.trim().isEmpty ? 'Type your email to continue.' : null));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reset-send')));
    await tester.pumpAndSettle();

    expect(find.text('Type your email to continue.'), findsOneWidget);
    expect(find.byKey(const Key('reset-email-field')), findsOneWidget);
  });
}
