import 'package:emart/l10n/tr.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

/// The short sentences the auth screens show. Each one names the situation and
/// says what the person can do next, in whichever language the app is in.
class AuthMessages {
  static String wrongCredentials() => tr(_wrongCredentials);
  static String noAccount() => tr(_noAccount);
  static String emailTaken() => tr(_emailTaken);
  static String emailTakenOther() => tr(_emailTakenOther);
  static String weakPassword() => tr(_weakPassword);
  static String missingPassword() => tr(_missingPassword);
  static String missingEmail() => tr(_missingEmail);
  static String tooMany() => tr(_tooMany);
  static String network() => tr(_network);
  static String invalidEmail() => tr(_invalidEmail);
  static String disabled() => tr(_disabled);
  static String recentLogin() => tr(_recentLogin);
  static String unavailable() => tr(_unavailable);
  static String noSuchSignInMethod() => tr(_noSuchMethod);
  static String secondStep() => tr(_secondStep);
  static String badCode() => tr(_badCode);
  static String generic() => tr(_generic);
  static String emailNotConfirmed() => tr(_emailNotConfirmed);
  static String resetTitle() => tr(_resetTitle);
  static String resetBody() => tr(_resetBody);
  static String resetSend() => tr(_resetSend);
  static String resetCancel() => tr(_resetCancel);
  static String resetSent() => tr(_resetSent);
}

// The English source strings. tr() turns each into the app's language.
const String _wrongCredentials =
    'Wrong email or password. Tap "Forgot password" to reset it.';
const String _noAccount =
    'No account with this email. Tap "Sign up" to create one.';
const String _emailTaken = 'This email is already registered. Sign in instead.';
const String _emailTakenOther =
    'This email is already registered a different way. Sign in the way you did before.';
const String _weakPassword = 'Password must be at least 6 characters.';
const String _missingPassword = 'Type your password to continue.';
const String _missingEmail = 'Type your email to continue.';
const String _tooMany = 'Too many attempts. Wait a minute and try again.';
const String _network =
    'The connection failed, not your details. Check your internet and try again.';
const String _invalidEmail =
    'That email address is not valid. Check it and try again.';
const String _disabled = 'This account is disabled. Contact the shop for help.';
const String _recentLogin = 'Please sign in again to continue.';
const String _unavailable =
    'Signing in is not available right now. Please try again later.';
const String _noSuchMethod =
    'That sign-in method is not available for this account.';
const String _secondStep =
    'This account needs a second step to sign in. Contact the shop for help.';
const String _badCode = 'That code is not right. Check it and try again.';
const String _generic = 'Something went wrong. Please try again.';

// The reset sheet. The confirmation never says whether the address has an
// account, so the screen cannot be used to find out which emails exist.
const String _resetTitle = 'Reset your password';
const String _resetBody = 'We will email you a link to set a new password.';
const String _resetSend = 'Send the link';
const String _resetCancel = 'Cancel';
const String _resetSent =
    'If there is an account for that email, a reset link is on its way. '
    'Check your inbox and the spam folder.';
const String _unexpected = 'Something unexpected happened';
const String _emailNotConfirmed =
    'Confirm your email address before signing in. Check your inbox.';
const String _supabaseOffline =
    'Signing in could not reach the server. Check your internet and try again.';

/// Every failure code the installed firebase_auth (4.6) documents, plus the
/// ones its platform implementations raise for the flows these screens use:
/// signing in, signing up, changing a password, and the second-factor and
/// action-code paths. A code that is missing here is not lost - it falls
/// through to the sentence that names it.
const Map<String, String> _sentenceForCode = <String, String>{
  // Email and password.
  'invalid-credential': _wrongCredentials,
  'invalid-login-credentials': _wrongCredentials,
  'wrong-password': _wrongCredentials,
  'user-not-found': _noAccount,
  'email-already-in-use': _emailTaken,
  'credential-already-in-use': _emailTaken,
  'account-exists-with-different-credential': _emailTakenOther,
  'provider-already-linked': _emailTakenOther,
  'weak-password': _weakPassword,
  'missing-password': _missingPassword,
  'missing-email': _missingEmail,
  'invalid-email': _invalidEmail,
  'invalid-recipient-email': _invalidEmail,
  'user-disabled': _disabled,
  // Limits, network, and the session itself.
  'too-many-requests': _tooMany,
  'quota-exceeded': _tooMany,
  'captcha-check-failed': _tooMany,
  'network-request-failed': _network,
  'requires-recent-login': _recentLogin,
  'user-token-expired': _recentLogin,
  'invalid-user-token': _recentLogin,
  // The project or the sign-in method, not the person.
  'operation-not-allowed': _unavailable,
  'admin-restricted-operation': _unavailable,
  'app-not-authorized': _unavailable,
  'invalid-api-key': _unavailable,
  'api-key-not-valid': _unavailable,
  'internal-error': _unavailable,
  'unauthorized-continue-uri': _unavailable,
  'no-such-provider': _noSuchMethod,
  'unsupported-first-factor': _noSuchMethod,
  // Codes and second factors.
  'invalid-verification-code': _badCode,
  'invalid-verification-id': _badCode,
  'missing-verification-code': _badCode,
  'missing-verification-id': _badCode,
  'code-expired': _badCode,
  'second-factor-invalid-code': _badCode,
  'invalid-action-code': _badCode,
  'expired-action-code': _badCode,
  'invalid-custom-token': _badCode,
  'custom-token-mismatch': _badCode,
  'multi-factor-auth-required': _secondStep,
  'second-factor-required': _secondStep,
  'missing-multi-factor-session': _secondStep,
  'invalid-multi-factor-session': _secondStep,
  'multi-factor-info-not-found': _secondStep,
};

/// Turns an auth failure into one of the sentences above.
///
/// Firebase's own text reads like
/// "firebase_auth/invalid-login-credentials An internal error has occurred
/// [ INVALID_LOGIN_CREDENTIALS ]", which is not for a shop's customers. That
/// goes to the log; the screen gets one sentence.
///
/// A code this file does not know still names itself, in the form
/// "Something unexpected happened (auth/xyz)", so a screenshot of the screen
/// identifies the cause instead of hiding it. The exception object itself is
/// never shown.
String friendlyAuthError(Object error) {
  debugPrint('auth error: $error');

  // Supabase answers with a sentence, not a code. The message is matched on the
  // stable part of it; anything unmatched still falls through to the generic
  // line with the raw text in the log.
  if (error is AuthException) {
    final String text = error.message.toLowerCase();
    final String? byText = _supabaseSentence(text, error.statusCode);
    if (byText != null) return tr(byText);
    return tr(_unexpected);
  }
  if (error is PostgrestException) {
    return tr(_unexpected);
  }
  final String raw = '$error'.toLowerCase();
  if (raw.contains('socketexception') ||
      raw.contains('failed host lookup') ||
      raw.contains('connection refused') ||
      raw.contains('clientexception')) {
    return tr(_supabaseOffline);
  }

  final String code = _codeOf(error);
  final String? sentence = _sentenceForCode[code];
  if (sentence != null) return tr(sentence);

  return code.isEmpty
      ? tr(_unexpected)
      : '${tr(_unexpected)} (auth/$code)';
}

/// The sentence for a Supabase auth message, or null when it is not one this
/// file knows. Matching is on the part of the message that does not change.
String? _supabaseSentence(String text, String? status) {
  if (text.contains('invalid login credentials') ||
      text.contains('invalid_grant')) {
    return _wrongCredentials;
  }
  if (text.contains('email not confirmed')) return _emailNotConfirmed;
  if (text.contains('user already registered') ||
      text.contains('already been registered')) {
    return _emailTaken;
  }
  if (text.contains('password should be at least') ||
      text.contains('weak password')) {
    return _weakPassword;
  }
  if (text.contains('unable to validate email') ||
      text.contains('invalid email') ||
      text.contains('email address') && text.contains('invalid')) {
    return _invalidEmail;
  }
  if (text.contains('user not found')) return _noAccount;
  if (status == '429' || text.contains('rate limit') || text.contains('too many')) {
    return _tooMany;
  }
  if (text.contains('signups not allowed')) return _unavailable;
  if (text.contains('failed to fetch') || text.contains('network')) {
    return _supabaseOffline;
  }
  return null;
}

/// The Firebase code behind a failure, or '' when there is none to be found.
String _codeOf(Object error) {
  if (error is FirebaseAuthException) return _normalise(error.code);

  // Anything that is not a FirebaseAuthException (a PlatformException from the
  // native side, a wrapped string) is read for a known code. Underscores are
  // normalised first: the native side says INVALID_LOGIN_CREDENTIALS, the Dart
  // code is invalid-login-credentials. Longest first, so
  // "invalid-login-credentials" is not mistaken for "invalid-credential".
  final String text = '$error'.toLowerCase().replaceAll('_', '-');
  final List<String> codes = _sentenceForCode.keys.toList()
    ..sort((String a, String b) => b.length.compareTo(a.length));
  for (final String code in codes) {
    if (text.contains(code)) return code;
  }
  return '';
}

/// The bare code: some SDK versions hand back "auth/invalid-credential" or
/// "firebase_auth/invalid-credential" instead of "invalid-credential", and a
/// prefix must not turn a known code into an unknown one.
String _normalise(String raw) {
  String code = raw.trim().toLowerCase();
  for (final String prefix in <String>['firebase_auth/', 'auth/']) {
    if (code.startsWith(prefix)) code = code.substring(prefix.length);
  }
  return code;
}

/// For failures that are not about signing in: one sentence for the screen,
/// the raw text to the log.
String friendlyError(Object error, {String fallback = ''}) {
  debugPrint('error: $error');
  return fallback.isEmpty ? AuthMessages.generic() : tr(fallback);
}

/// Codes that mean "no account with that address". A reset request answers them
/// the same way as a real send, so the screen cannot be used to find out which
/// addresses are registered.
const Set<String> _noSuchAccount = <String>{
  'user-not-found',
  'invalid-credential',
  'invalid-login-credentials',
};

/// What to show when a password-reset request failed, or null when the person
/// should be told a link is on its way - which includes an address that has no
/// account, because saying so would reveal which emails exist.
String? passwordResetError(Object error) {
  if (_noSuchAccount.contains(_codeOf(error))) {
    debugPrint('password reset: answered as sent (no account for that address)');
    return null;
  }
  return friendlyAuthError(error);
}
