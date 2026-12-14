// A failed read or write says something a person can act on, in the app's
// language. The raw exception goes to the log; a code nobody mapped still names
// itself, so a screenshot identifies the cause.

import 'package:emart/services/data_errors.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const String _noAccess = 'You do not have access to this. Sign in again.';
const String _offline =
    'The connection failed, not your data. Check your internet and try again.';

/// A failure that carries a code, the way the store reports one. Supabase's own
/// error types are not needed for this: what matters is a code the screens can
/// turn into a sentence.
class _StoreError implements Exception {
  _StoreError(this.code);

  final String code;

  @override
  String toString() => 'PostgrestException: $code';
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.locale = const Locale('en');
  });

  test('a refused read is one sentence, and never the raw text', () {
    final String message = friendlyDataError(_StoreError('permission-denied'));
    expect(message, _noAccess);
    expect(message.contains('permission-denied'), isFalse);
    expect(message.contains('permission'), isFalse);
  });

  test('a refused read is the same sentence in Arabic', () {
    Get.locale = const Locale('ar');
    expect(
        friendlyDataError(
            _StoreError('permission-denied')),
        'ليس لديك صلاحية لعرض هذا. سجل الدخول من جديد.');
  });

  test('an offline read says it is the connection', () {
    expect(
        friendlyDataError(_StoreError('unavailable')),
        _offline);
  });

  test('a code nobody mapped says so without leaking the code', () {
    // Firebase used to carry the code on the exception, so the sentence could
    // name it. The store's errors carry a Postgres code instead, which is
    // logged rather than shown: the person gets the plain sentence.
    expect(
        friendlyDataError(_StoreError('some-new-code')),
        'Something unexpected happened');
  });

  test('a platform failure still finds its code in the text', () {
    final String message = friendlyDataError(
        'PlatformException(cloud_firestore, PERMISSION_DENIED: nope)');
    expect(message, _noAccess);
  });

  test('a failure with no code stays short', () {
    final String message = friendlyDataError(StateError('socket closed'));
    expect(message, 'Something unexpected happened');
    expect(message.contains('socket'), isFalse);
  });
}
