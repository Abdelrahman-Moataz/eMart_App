/// Reading a product's price and stock without guessing their type.
///
/// The catalogue has two shapes: the seeded products store p_price and
/// p_quantity as numbers, and the ones saved from the vendor screen store them
/// as text. A screen that calls int.parse() on the number shape throws, and a
/// thrown error inside a button's handler leaves the screen exactly as it was -
/// which looks like a dead button, not like a failure.
int productPrice(dynamic data) => _asInt(data is Map ? data['p_price'] : null);

int productStock(dynamic data) =>
    _asInt(data is Map ? data['p_quantity'] : null);

int _asInt(dynamic raw) {
  if (raw is int) return raw;
  if (raw is double) return raw.round();
  if (raw is String) {
    final String text = raw.trim();
    final int dot = text.indexOf('.');
    return int.tryParse(dot < 0 ? text : text.substring(0, dot)) ?? 0;
  }
  return 0;
}
