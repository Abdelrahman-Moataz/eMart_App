import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/widgets_common/bg_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'categories_details.dart';

/// The shop's sections.
///
/// The tiles are counted from the catalogue itself: every subcategory that has
/// products becomes a card, with how many products sit inside it. Nothing is
/// hardcoded, so the tab always matches what the shop actually sells.
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({Key? key}) : super(key: key);

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  // Built once: a stream created inside build() resubscribes on every frame
  // and never settles.
  late Stream<List<Map<String, dynamic>>> _products;

  @override
  void initState() {
    super.initState();
    _products = _open();
  }

  void _reload() => setState(() => _products = _open());

  /// A stream that throws while being created becomes an error state, not a
  /// blank tab.
  Stream<List<Map<String, dynamic>>> _open() {
    try {
      return ShopApi.products();
    } catch (e) {
      return Stream<List<Map<String, dynamic>>>.error(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return bgWidget(
      Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            tr('Categories'),
            style: Ordbek.title.copyWith(color: whiteColor, fontSize: 18),
          ),
        ),
        body: StreamBuilder<List<Map<String, dynamic>>>(
          stream: _products,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _CategoryMessage(
                text: tr('The sections could not load'),
                detail: '${snapshot.error}',
                onRetry: _reload,
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation(whiteColor),
                ),
              );
            }

            final List<_Section> sections = _sectionsOf(snapshot.data!);
            if (sections.isEmpty) {
              return _CategoryMessage(
                text: tr('No products yet'),
                onRetry: _reload,
              );
            }

            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              itemCount: sections.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 148,
              ),
              itemBuilder: (context, i) => _SectionCard(
                section: sections[i],
                onTap: () => Get.to(
                  () => CategoryDetails(title: sections[i].name),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Groups the catalogue by subcategory, biggest section first.
  static List<_Section> _sectionsOf(List<Map<String, dynamic>> products) {
    final Map<String, int> counts = <String, int>{};
    for (final Map<String, dynamic> p in products) {
      final String name = '${p['p_subcategory'] ?? p['sub'] ?? ''}'.trim();
      if (name.isEmpty) continue;
      counts[name] = (counts[name] ?? 0) + 1;
    }
    final List<_Section> out = counts.entries
        .map((e) => _Section(e.key, e.value))
        .toList()
      ..sort((a, b) {
        final int byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.name.compareTo(b.name);
      });
    return out;
  }
}

/// One section and how many products it holds.
class _Section {
  const _Section(this.name, this.count);

  final String name;
  final int count;
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section, required this.onTap});

  final _Section section;
  final VoidCallback onTap;

  static const Map<String, IconData> _icons = <String, IconData>{
    'Audio': Icons.headphones_rounded,
    'Charging': Icons.bolt_rounded,
    'Cables': Icons.cable_rounded,
    'Computer': Icons.laptop_mac_rounded,
    'Storage': Icons.sd_storage_rounded,
    'Wearables': Icons.watch_rounded,
    'Phone accessories': Icons.phone_iphone_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: whiteColor,
      borderRadius: Ordbek.cardRadius,
      child: InkWell(
        borderRadius: Ordbek.cardRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: brandSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _icons[section.name] ?? Icons.storefront_rounded,
                  color: brandColor,
                  size: 24,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(section.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ordbek.title.copyWith(fontSize: 15),
                  ),
                  4.heightBox,
                  Text(
                    '${section.count} ${tr('products')}',
                    style: Ordbek.caption.copyWith(color: fontGrey),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The two states a section list can be in: nothing to show, or a failure.
class _CategoryMessage extends StatelessWidget {
  const _CategoryMessage({
    required this.text,
    this.detail,
    required this.onRetry,
  });

  final String text;
  final String? detail;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.storefront_rounded, color: whiteColor, size: 40),
            12.heightBox,
            Text(
              text,
              textAlign: TextAlign.center,
              style: Ordbek.title.copyWith(color: whiteColor, fontSize: 16),
            ),
            if (detail != null) ...[
              6.heightBox,
              Text(
                detail!,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Ordbek.caption.copyWith(color: whiteColor),
              ),
            ],
            16.heightBox,
            TextButton(
              onPressed: onRetry,
              child: Text(
                tr('Try again'),
                style: Ordbek.caption.copyWith(
                  color: whiteColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
