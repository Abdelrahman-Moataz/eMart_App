import 'package:emart/l10n/tr.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Short sentences for a failed read or write, in the app's language.
///
/// The raw exception goes to the log, never to a screen: "The caller does not
/// have permission to execute the specified operation
/// [cloud_firestore/permission-denied]" is not something a shop's customer can
/// act on. A code nobody has mapped still names itself, so a screenshot says
/// what happened.
const String _noAccess = 'You do not have access to this. Sign in again.';
const String _offline =
    'The connection failed, not your data. Check your internet and try again.';
const String _missing = 'This is no longer available.';
const String _unexpected = 'Something unexpected happened';

String friendlyDataError(Object error) {
  final String code = _codeOf(error);
  debugPrint('data error: $error');

  switch (code) {
    case 'permission-denied':
    case 'unauthenticated':
      return tr(_noAccess);
    case 'unavailable':
    case 'deadline-exceeded':
    case 'network-request-failed':
      return tr(_offline);
    case 'not-found':
      return tr(_missing);
    default:
      return code.isEmpty
          ? tr(_unexpected)
          : '${tr(_unexpected)} (firestore/$code)';
  }
}

const List<String> _codes = <String>[
  'permission-denied',
  'unauthenticated',
  'unavailable',
  'deadline-exceeded',
  'failed-precondition',
  'resource-exhausted',
  'already-exists',
  'invalid-argument',
  'data-loss',
  'not-found',
  'aborted',
  'cancelled',
  'internal',
];

String _codeOf(Object error) {
  if (error is FirebaseException) return error.code;
  // The native side says PERMISSION_DENIED; the Dart code is permission-denied.
  final String text = '$error'.toLowerCase().replaceAll('_', '-');
  for (final String code in _codes) {
    if (text.contains(code)) return code;
  }
  return '';
}
