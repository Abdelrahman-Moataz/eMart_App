import 'package:emart/l10n/tr.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:emart/services/write_guard.dart';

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
const String _duplicate = 'That already exists.';
const String _tooLong = 'That is too long to save.';
const String _soldOut =
    'Some of these are sold out now. Lower the quantity and try again.';

String friendlyDataError(Object error) {
  debugPrint('data error: $error');

  // A write the policies refused. Postgres answers a refused write with zero
  // rows and no error at all, so the guard raises this instead: the person sees
  // the same sentence a refused Firestore write used to give them.
  if (error is WriteRefused) return tr(_noAccess);

  // PostgREST failures. 42501 is a row level security refusal; PGRST116 is a
  // query that expected one row and found none.
  if (error is PostgrestException) {
    if (error.code == '42501') return tr(_noAccess);
    if (error.code == 'PGRST116') return tr(_missing);
    if (error.code == '23505') return tr(_duplicate);
    if (error.code == '23503') return tr(_missing);
    if (error.code == '23514' || error.code == '22001') return tr(_tooLong);
    // The stock trigger refused a line for asking more than is left.
    if (error.code == '22023') return tr(_soldOut);
    return tr(_unexpected);
  }
  if (error is AuthException) return tr(_noAccess);

  final String code = _codeOf(error);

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
