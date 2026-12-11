// A failed read or write says something a person can act on, in the app's
// language. The raw exception goes to the log; a code nobody mapped still names
// itself, so a screenshot identifies the cause.

import 'package:emart/services/data_errors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const String _noAccess = 'You do not have access to this. Sign in again.';
const String _offline =
    'The connection failed, not your data. Check your internet and try again.';

void main() {
  setUp(() {
    Get.testMode = true;
    Get.locale = const Locale('en');
  });

  test('a refused read is one sentence, and never the raw text', () {
    final String message = friendlyDataError(FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
      message: 'The caller does not have permission to execute the specified '
          'operation',
    ));
    expect(message, _noAccess);
    expect(message.contains('permission-denied'), isFalse);
    expect(message.contains('caller'), isFalse);
  });

  test('a refused read is the same sentence in Arabic', () {
    Get.locale = const Locale('ar');
    expect(
        friendlyDataError(
            FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied')),
        'ليس لديك صلاحية لعرض هذا. سجل الدخول من جديد.');
  });

  test('an offline read says it is the connection', () {
    expect(
        friendlyDataError(FirebaseException(
            plugin: 'cloud_firestore', code: 'unavailable')),
        _offline);
  });

  test('a code nobody mapped names itself', () {
    expect(
        friendlyDataError(
            FirebaseException(plugin: 'cloud_firestore', code: 'some-new-code')),
        'Something unexpected happened (firestore/some-new-code)');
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
