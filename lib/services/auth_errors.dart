import 'package:emart/l10n/tr.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// The short sentences the auth screens show. Each one names the situation and
/// says what the person can do next, in whichever language the app is in.
class AuthMessages {
  static String wrongCredentials() =>
      tr('Wrong email or password. Tap "Forgot password" to reset it.');
  static String noAccount() =>
      tr('No account with this email. Tap "Sign up" to create one.');
  static String emailTaken() =>
      tr('This email is already registered. Sign in instead.');
  static String weakPassword() => tr('Password must be at least 6 characters.');
  static String tooMany() =>
      tr('Too many attempts. Wait a minute and try again.');
  static String network() => tr(
      'The connection failed, not your details. Check your internet and try again.');
  static String invalidEmail() =>
      tr('That email address is not valid. Check it and try again.');
  static String disabled() =>
      tr('This account is disabled. Contact the shop for help.');
  static String recentLogin() => tr('Please sign in again to continue.');
  static String unavailable() =>
      tr('Signing in is not available right now. Please try again later.');
  static String generic() => tr('Something went wrong. Please try again.');
}

/// Turns an auth failure into one of the sentences above.
///
/// Firebase's own text reads like
/// "firebase_auth/invalid-login-credentials An internal error has occurred
/// [ INVALID_LOGIN_CREDENTIALS ]", which is not for a shop's customers. That
/// goes to the log; the screen gets one sentence.
String friendlyAuthError(Object error) {
  String code = '';
  if (error is FirebaseAuthException) {
    code = error.code;
  } else {
    final String text = '$error'.toLowerCase();
    if (text.contains('invalid_login_credentials') ||
        text.contains('invalid-credential') ||
        text.contains('wrong-password') ||
        text.contains('user-not-found')) {
      code = 'invalid-credential';
    } else if (text.contains('email-already-in-use')) {
      code = 'email-already-in-use';
    } else if (text.contains('weak-password')) {
      code = 'weak-password';
    } else if (text.contains('too-many-requests')) {
      code = 'too-many-requests';
    } else if (text.contains('network')) {
      code = 'network-request-failed';
    }
  }

  debugPrint('auth error: $error');

  switch (code) {
    case 'invalid-credential':
    case 'invalid-login-credentials':
    case 'wrong-password':
    case 'internal-error':
      return AuthMessages.wrongCredentials();
    case 'user-not-found':
      return AuthMessages.noAccount();
    case 'email-already-in-use':
      return AuthMessages.emailTaken();
    case 'weak-password':
      return AuthMessages.weakPassword();
    case 'invalid-email':
      return AuthMessages.invalidEmail();
    case 'too-many-requests':
      return AuthMessages.tooMany();
    case 'network-request-failed':
      return AuthMessages.network();
    case 'user-disabled':
      return AuthMessages.disabled();
    case 'requires-recent-login':
      return AuthMessages.recentLogin();
    case 'operation-not-allowed':
    case 'admin-restricted-operation':
      return AuthMessages.unavailable();
    default:
      return AuthMessages.generic();
  }
}

/// For failures that are not about signing in: one sentence for the screen,
/// the raw text to the log.
String friendlyError(Object error, {String fallback = ''}) {
  debugPrint('error: $error');
  return fallback.isEmpty ? AuthMessages.generic() : tr(fallback);
}
