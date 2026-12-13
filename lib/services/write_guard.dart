import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A write that changed nothing.
///
/// Firestore refused a forbidden write with an error. Postgres row level
/// security does not: the statement succeeds and touches zero rows. To a
/// screen the two look the same until someone checks, which is how a button
/// ends up doing nothing at all.
///
/// So every write in the app asks for the rows it touched and comes through
/// here. Zero rows is a refusal, and a refusal is thrown like any other data
/// error, which means `friendlyDataError` turns it into the same sentence the
/// screens already show.
class WriteRefused implements Exception {
  /// What was being written, for the log: "add to cart", "place order".
  final String what;

  WriteRefused(this.what);

  @override
  String toString() => 'WriteRefused($what)';
}

/// Run a write that returns the rows it touched, and refuse silence.
///
/// Call the write with `.select()` so PostgREST returns the affected rows:
///
///   await guardedWrite(() => db.from('cart').insert(row).select());
///
/// An insert, update or delete that the policies allowed comes back with at
/// least one row. One that was filtered out comes back empty, and that is a
/// refusal.
Future<List<Map<String, dynamic>>> guardedWrite(
  Future<dynamic> Function() write, {
  required String what,
}) async {
  final dynamic result = await write();
  final List<Map<String, dynamic>> rows = asRows(result);
  if (rows.isEmpty) {
    debugPrint('write refused: $what (0 rows changed)');
    throw WriteRefused(what);
  }
  return rows;
}

/// Run a stored function and refuse a null answer.
///
/// `place_order` and `open_chat` write several rows in one statement and
/// return the id they made. A null return means nothing was written.
Future<T> guardedRpc<T>(
  Future<T?> Function() call, {
  required String what,
}) async {
  final T? result = await call();
  if (result == null) {
    debugPrint('rpc returned nothing: $what');
    throw WriteRefused(what);
  }
  return result;
}

/// Whatever PostgREST answered, as a list of rows.
///
/// A single row (`.single()`, an rpc returning one object) is one row; a null
/// or anything else is none.
List<Map<String, dynamic>> asRows(dynamic data) {
  final List<Map<String, dynamic>> out = <Map<String, dynamic>>[];
  if (data is List) {
    for (final dynamic item in data) {
      final Map<String, dynamic>? row = asRow(item);
      if (row != null) out.add(row);
    }
  } else {
    final Map<String, dynamic>? row = asRow(data);
    if (row != null) out.add(row);
  }
  return out;
}

/// One row as a plain map, or null when it is not a row.
Map<String, dynamic>? asRow(dynamic item) {
  if (item is Map<String, dynamic>) return item;
  if (item is Map) {
    try {
      return Map<String, dynamic>.from(item);
    } catch (_) {
      return null;
    }
  }
  return null;
}
