// The catalogue stream must be a Stream<List<Map>>, not a raw snapshot stream.
//
// A release build died with:
//   type '_MapStream<QuerySnapshot<Map<String, dynamic>>, dynamic>' is not a
//   subtype of type 'Stream<List<Map<String, dynamic>>>'
// because the mapping from a snapshot to a list was never typed, so the cast
// happened at runtime on the device. These tests hold the types down.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/services/shop_api.dart';
import 'package:flutter_test/flutter_test.dart';

/// A snapshot with one document, without a Firebase project.
class _FakeSnapshot implements QuerySnapshot<Map<String, dynamic>> {
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs =>
      <QueryDocumentSnapshot<Map<String, dynamic>>>[_FakeDoc()];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDoc implements QueryDocumentSnapshot<Map<String, dynamic>> {
  @override
  String get id => 'doc-1';

  @override
  Map<String, dynamic> data() => <String, dynamic>{'p_name': 'Aria'};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('the service hands back a typed snapshot stream', () {
    // Compile-time: if the service ever goes back to returning dynamic, this
    // line stops compiling.
    final Stream<QuerySnapshot<Map<String, dynamic>>> Function() products =
        FireStoreServices.allProducts;
    final Stream<QuerySnapshot<Map<String, dynamic>>> Function(String) byCat =
        FireStoreServices.getProducts;
    expect(products, isNotNull);
    expect(byCat, isNotNull);
  });

  test('the shop seam is declared as a list stream', () {
    final Stream<List<Map<String, dynamic>>> Function() catalogue =
        ShopApi.products;
    expect(catalogue, isNotNull);
  });

  test('mapping a real snapshot stream yields the list the builder expects',
      () async {
    final Stream<QuerySnapshot<Map<String, dynamic>>> real =
        Stream<QuerySnapshot<Map<String, dynamic>>>.value(_FakeSnapshot());

    final Stream<List<Map<String, dynamic>>> mapped =
        real.map<List<Map<String, dynamic>>>(ShopApi.toDocs);

    final List<Map<String, dynamic>> rows = await mapped.first;
    expect(rows, hasLength(1));
    expect(rows.first['p_name'], 'Aria');
    expect(rows.first['_id'], 'doc-1');
  });
}
