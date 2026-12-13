// The catalogue stream must be a Stream<List<Map>>, not a raw snapshot stream.
//
// A release build once died with a stream-type cast because the mapping from a
// result to a list was never typed, so the cast happened at runtime on the
// device. These tests hold the types down: every read hands back plain rows.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/services/shop_api.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _fakeRow() => <String, dynamic>{
      'id': 'doc-1',
      'p_name': 'Aria',
    };

void main() {
  test('the service hands back a typed row stream', () {
    // Compile-time: if the service ever goes back to returning dynamic, this
    // line stops compiling. Every read is a list of plain rows now, whichever
    // database is behind it.
    final Stream<List<Map<String, dynamic>>> Function() products =
        FireStoreServices.allProducts;
    final Stream<List<Map<String, dynamic>>> Function(String) byCat =
        FireStoreServices.getProducts;
    expect(products, isNotNull);
    expect(byCat, isNotNull);
    expect(_fakeRow()['id'], 'doc-1');
  });

  test('the shop seam is declared as a list stream', () {
    final Stream<List<Map<String, dynamic>>> Function() catalogue =
        ShopApi.products;
    expect(catalogue, isNotNull);
  });

  test('rows coming out of the shop seam carry their id', () async {
    // A row from any source - a query, a view, a test fixture - comes out of
    // the seam with `_id` set, which is the name every screen reads.
    final List<Map<String, dynamic>> rows =
        ShopApi.toDocs(<dynamic>[_fakeRow()]);
    expect(rows, hasLength(1));
    expect(rows.first['p_name'], 'Aria');
    expect(rows.first['_id'], 'doc-1');
  });
}
