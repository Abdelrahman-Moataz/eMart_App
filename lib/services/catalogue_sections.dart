/// One place decides which section a product belongs to.
///
/// The home chips, the sections tab and the section screen all read this, so a
/// product can never sit in one section on one screen and a different one on
/// another. The value compared is always the value stored on the document; the
/// Arabic label is only ever a display concern, applied with tr() at the point
/// of drawing.
class CatalogueSections {
  const CatalogueSections._();

  /// The stored section of a product: its subcategory, else its category.
  /// Whitespace is trimmed once, here, and never anywhere else.
  static String of(Map<String, dynamic> product) {
    final String sub = _text(product['p_subcategory'] ?? product['sub']);
    if (sub.isNotEmpty) return sub;
    return _text(product['p_category']);
  }

  /// Every section the catalogue actually holds, biggest first, then by name.
  /// These strings are exactly the values stored on the documents.
  static List<String> ofCatalogue(List<Map<String, dynamic>> products) {
    final Map<String, int> counts = <String, int>{};
    for (final Map<String, dynamic> p in products) {
      final String name = of(p);
      if (name.isEmpty) continue;
      counts[name] = (counts[name] ?? 0) + 1;
    }
    final List<String> names = counts.keys.toList()
      ..sort((a, b) {
        final int byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    return names;
  }

  /// How many products a section holds.
  static int countOf(List<Map<String, dynamic>> products, String section) =>
      products.where((p) => of(p) == section).length;

  /// The products inside one section, plus anything filed under that value as
  /// its category.
  static List<Map<String, dynamic>> inSection(
    List<Map<String, dynamic>> products,
    String section,
  ) {
    final String wanted = section.trim();
    return products
        .where((p) =>
            of(p) == wanted || _text(p['p_category']) == wanted)
        .toList();
  }

  static String _text(dynamic value) => value == null ? '' : '$value'.trim();
}
