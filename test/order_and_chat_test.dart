// Two screens that crashed or sat blank on the device.
//
// The orders screen read a field the documents do not always carry
// ("field does not exist within the DocumentSnapshotPlatform"), and the chat
// screen had no empty state, so an empty conversation looked like a broken
// screen.

import 'package:emart/l10n/tr.dart';
import 'package:emart/services/doc.dart';
import 'package:emart/views/order_screen/orders_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A document map that throws when a field is missing, exactly like
/// QueryDocumentSnapshot does on the device.
class _StrictDoc {
  _StrictDoc(this.fields);

  final Map<String, dynamic> fields;

  Map<String, dynamic> data() => fields;

  dynamic operator [](String key) {
    if (!fields.containsKey(key)) {
      throw StateError(
          'Bad state: field does not exist within the DocumentSnapshotPlatform');
    }
    return fields[key];
  }
}

void main() {
  test('a missing order field is an absent value, not a crash', () {
    final _StrictDoc order = _StrictDoc(<String, dynamic>{
      'order_code': 'EM-1',
      'total_amount': 1450,
    });

    // This is the read that crashed the screen.
    expect(orderField(order, 'order_returned'), isNull);
    expect(orderField(order, 'order_returned', fallback: false), isFalse);
    expect(orderField(order, 'order_code', fallback: ''), 'EM-1');
    expect(orderDate(order), '');
  });

  test('a present order date formats, whatever its type', () {
    final _StrictDoc order = _StrictDoc(<String, dynamic>{
      'order_date': DateTime(2026, 12, 11),
    });
    expect(orderDate(order), isNotEmpty);
  });
}
