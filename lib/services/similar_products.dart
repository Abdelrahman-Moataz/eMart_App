import 'package:emart/services/product_fields.dart';

/// Picks the products shown under a product as "you may also like".
///
/// The shop's categories are far too coarse to group by - 35 of the 36 products
/// are "Electronics" - so the shelf is the subcategory (Audio, Charging,
/// Computer, ...), and price is what orders the shelf, because the catalogue
/// runs from 90 to 12,000. A product with no neighbours returns nothing, and
/// the section is hidden rather than filled with unrelated items.
List<Map<String, dynamic>> similarProducts(
  Map<String, dynamic> current,
  Iterable<Map<String, dynamic>> pool, {
  int limit = 6,
  int minShelf = 3,
}) {
  final String selfId = '${current['_id'] ?? ''}'.trim();
  final String selfName = '${current['p_name'] ?? ''}'.trim();
  final String shelf = '${current['p_subcategory'] ?? ''}'.trim().toLowerCase();
  final String aisle = '${current['p_category'] ?? ''}'.trim().toLowerCase();
  final int price = productPrice(current);

  bool isSelf(Map<String, dynamic> product) {
    if (selfId.isNotEmpty) return '${product['_id'] ?? ''}'.trim() == selfId;
    return '${product['p_name'] ?? ''}'.trim() == selfName &&
        productPrice(product) == price;
  }

  final List<Map<String, dynamic>> sameShelf = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> sameAisle = <Map<String, dynamic>>[];
  for (final Map<String, dynamic> product in pool) {
    if (isSelf(product)) continue;
    final String productShelf =
        '${product['p_subcategory'] ?? ''}'.trim().toLowerCase();
    final String productAisle =
        '${product['p_category'] ?? ''}'.trim().toLowerCase();
    if (shelf.isNotEmpty && productShelf == shelf) {
      sameShelf.add(product);
    } else if (aisle.isNotEmpty && productAisle == aisle) {
      sameAisle.add(product);
    }
  }

  int byPrice(Map<String, dynamic> a, Map<String, dynamic> b) =>
      (productPrice(a) - price).abs().compareTo((productPrice(b) - price).abs());
  sameShelf.sort(byPrice);
  sameAisle.sort(byPrice);

  final List<Map<String, dynamic>> picks =
      sameShelf.take(limit).toList(growable: true);
  if (picks.length < minShelf) {
    for (final Map<String, dynamic> product in sameAisle) {
      if (picks.length >= limit) break;
      picks.add(product);
    }
  }
  return picks;
}
