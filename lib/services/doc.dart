import 'package:cloud_firestore/cloud_firestore.dart';

import 'dates.dart';

/// Reading a stored document without assuming its shape.
///
/// `snapshot['field']` throws when the document has no such field, and
/// `snapshot['field'] ?? fallback` does not help: the throw happens before the
/// null check ever runs. Values also come in more than one shape, because the
/// app writes some documents and older or seeded ones carry another: a date is
/// a Timestamp here and an ISO string there, a price is a number or text, a
/// list is sometimes absent.
///
/// Every screen reads documents through these helpers, so a missing or odd
/// value comes back as an absent value instead of taking the screen down.

/// The document's fields as a plain map, or null when there is nothing to read.
Map<String, dynamic>? docData(dynamic doc) {
  if (doc == null) return null;
  if (doc is Map) {
    try {
      return Map<String, dynamic>.from(doc);
    } catch (_) {
      return null;
    }
  }
  try {
    final dynamic inner = doc.data();
    if (inner is Map) return Map<String, dynamic>.from(inner);
  } catch (_) {
    // Not a snapshot and not a map: nothing readable here.
  }
  return null;
}

/// One field, or [fallback] when the document has no value there.
dynamic docField(dynamic doc, String field, {dynamic fallback}) {
  final Map<String, dynamic>? map = docData(doc);
  if (map == null) return fallback;
  final dynamic raw = map[field];
  return raw ?? fallback;
}

/// A field as text. Numbers and booleans print; a literal "null" never does.
String docText(dynamic doc, String field, {String fallback = ''}) {
  final dynamic raw = docField(doc, field);
  if (raw == null) return fallback;
  final String text = '$raw'.trim();
  if (text.isEmpty || text.toLowerCase() == 'null') return fallback;
  return text;
}

/// A field as a list, or empty when it is missing or not a list.
List<dynamic> docList(dynamic doc, String field) {
  final dynamic raw = docField(doc, field);
  if (raw is List) return raw;
  return const <dynamic>[];
}

/// A field as a list of maps, skipping entries that are not documents.
List<Map<String, dynamic>> docMaps(dynamic doc, String field) {
  final List<Map<String, dynamic>> out = <Map<String, dynamic>>[];
  for (final dynamic item in docList(doc, field)) {
    final Map<String, dynamic>? map = docData(item);
    if (map != null) out.add(map);
  }
  return out;
}

/// A flag that is only true when the document actually says true.
bool docFlag(dynamic doc, String field) => docField(doc, field) == true;

/// One field of an order document, or [fallback] when it is not there.
dynamic orderField(dynamic data, String field, {dynamic fallback}) =>
    docField(data, field, fallback: fallback);

/// The order date, formatted, whether it was stored as a timestamp or as text.
String orderDate(dynamic data) {
  final dynamic raw = orderField(data, 'order_date');
  if (raw == null) return '';
  // Stored as a Timestamp by the app, but a seeded order carries an ISO
  // string: both format, and an unreadable one shows as empty instead of
  // taking the screen down.
  return formatDate(raw);
}
