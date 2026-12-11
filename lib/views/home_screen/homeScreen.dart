import 'dart:async';

import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/home_controller.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/firestore_services.dart';
import 'package:emart/services/shop_api.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/auth_screen/login_screen.dart';
import 'package:emart/views/cart_screen/cart_screen.dart';
import 'package:emart/views/category_screen/items_details.dart';
import 'package:emart/views/home_screen/search_screen.dart';
import 'package:emart/widgets_common/ordbek_widgets.dart';

/// The shop's front page.
///
/// [HomeScreen] only fetches; [HomeBody] draws. That split lets the layout be
/// rendered with sample data outside the app (screenshots, previews) and keeps
/// the Firestore wiring in one small place.
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Created once. Building a future or a stream inside build() restarts the
  // subscription on every frame, so the snapshot never settles and the shop
  // sits on skeletons forever, which on a phone looks like an empty shop.
  late Future<List<Map<String, dynamic>>> _featured;
  late Stream<List<Map<String, dynamic>>> _products;

  /// Set when the catalogue stream has delivered at least once.
  bool _gotData = false;

  /// Set when the stream has neither delivered nor failed for a long time, so
  /// the screen says so instead of showing skeletons forever.
  bool _stalled = false;
  Timer? _stallTimer;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void dispose() {
    _stallTimer?.cancel();
    super.dispose();
  }

  void _listen() {
    _stallTimer?.cancel();
    _stalled = false;
    // Creating the stream can throw (no Firebase app, bad collection path).
    // Turn that into the error state instead of an exception that leaves the
    // tab blank.
    try {
      _featured = ShopApi.featured();
    } catch (e) {
      _featured = Future<List<Map<String, dynamic>>>.error(e);
    }
    try {
      _products = ShopApi.products();
    } catch (e) {
      _products = Stream<List<Map<String, dynamic>>>.error(e);
    }
    _stallTimer = Timer(const Duration(seconds: 10), () {
      if (!mounted || _gotData) return;
      setState(() => _stalled = true);
    });
  }

  Future<void> _refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    setState(_listen);
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(HomeController());

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _featured,
      builder: (context, featuredSnapshot) {
        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: _products,
          builder: (context, productsSnapshot) {
            if (productsSnapshot.hasData) _gotData = true;

            // A failed read used to look like an empty shop: the skeletons
            // stayed up and the error was never shown. Say what happened and
            // offer a retry instead.
            if (productsSnapshot.hasError) {
              return _ShopMessage(
                state: _ShopState.error,
                detail: '${productsSnapshot.error}',
                onRetry: () => setState(_listen),
              );
            }
            if (_stalled && !productsSnapshot.hasData) {
              return _ShopMessage(
                state: _ShopState.timeout,
                detail: tr('The shop has not answered yet'),
                onRetry: () => setState(_listen),
              );
            }

            final Widget body = HomeBody(
              featured: featuredSnapshot.data ?? const [],
              products: productsSnapshot.data ?? const [],
              loading: !productsSnapshot.hasData,
              greeting: controller.userName,
              onRefresh: _refresh,
            );
            if (productsSnapshot.hasData) return body;

            // Still loading: the skeletons, plus a pill that names the state so
            // a screenshot is unmistakable.
            return Stack(
              children: [
                body,
                Positioned(
                  bottom: 96,
                  left: 0,
                  right: 0,
                  child: Center(child: _LoadingPill()),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

/// The pill the shop wears while its catalogue is on the way.
class _LoadingPill extends StatelessWidget {
  const _LoadingPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: BorderRadius.circular(999),
        boxShadow: Ordbek.liftShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            height: 12,
            width: 12,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation(fontGrey),
            ),
          ),
          8.widthBox,
          Text(
            tr('Loading the shop'),
            style: Ordbek.caption.copyWith(
              color: fontGrey,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// The three things the shop can be doing before it shows products.
///
/// They are drawn to look nothing alike, so a screenshot alone says which one
/// a phone is stuck on: grey skeletons while loading, an amber hourglass when
/// the shop has not answered, a red box with the error text when the read
/// failed.
enum _ShopState { loading, timeout, error }

/// What the shop shows when it is still waiting, or when it gave up.
class _ShopMessage extends StatelessWidget {
  const _ShopMessage({
    required this.state,
    this.detail,
    required this.onRetry,
  });

  final _ShopState state;
  final String? detail;
  final VoidCallback onRetry;

  static const Color _amber = Color(0xFFE08A16);
  static const Color _red = Color(0xFFC8392B);

  Color get _accent => state == _ShopState.error ? _red : _amber;

  IconData get _icon => state == _ShopState.error
      ? Icons.error_outline_rounded
      : Icons.hourglass_bottom_rounded;

  String get _title => state == _ShopState.error
      ? tr('The shop could not load')
      : tr('Still waiting for the shop');

  String get _chip => state == _ShopState.error ? tr('Error') : tr('Timeout');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _chip,
                    style: Ordbek.caption.copyWith(
                      color: _accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                18.heightBox,
                Container(
                  height: 72,
                  width: 72,
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(_icon, size: 36, color: _accent),
                ),
                18.heightBox,
                Text(
                  _title,
                  textAlign: TextAlign.center,
                  style: Ordbek.title.copyWith(fontSize: 17),
                ),
                if (detail != null) ...[
                  10.heightBox,
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: state == _ShopState.error
                          ? const Color(0xFFF7F1F0)
                          : const Color(0xFFFBF6EC),
                      borderRadius: Ordbek.cardRadius,
                      border: Border.all(color: _accent.withOpacity(0.25)),
                    ),
                    child: Text(
                      detail!,
                      textAlign: TextAlign.center,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: Ordbek.caption.copyWith(color: darkFontGrey),
                    ),
                  ),
                ],
                18.heightBox,
                SizedBox(
                  width: 180,
                  child: ElevatedButton(
                    onPressed: onRetry,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: whiteColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: Ordbek.pillRadius,
                      ),
                    ),
                    child: Text(
                      tr('Try again'),
                      style: Ordbek.caption.copyWith(
                        color: whiteColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeBody extends StatefulWidget {
  const HomeBody({
    Key? key,
    required this.featured,
    required this.products,
    this.loading = false,
    this.greeting = '',
    this.onRefresh,
    this.interactive = true,
  }) : super(key: key);

  final List<Map<String, dynamic>> featured;
  final List<Map<String, dynamic>> products;
  final bool loading;
  final String greeting;
  final Future<void> Function()? onRefresh;

  /// False in previews: taps animate but do not open other screens.
  final bool interactive;

  @override
  State<HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<HomeBody> {
  final TextEditingController _search = TextEditingController();
  int _category = 0;
  final Set<String> _wishlisted = {};

  @override
  void initState() {
    super.initState();
    _rememberWishlist();
  }

  @override
  void didUpdateWidget(covariant HomeBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.products != widget.products) _rememberWishlist();
  }

  void _rememberWishlist() {
    final String? uid = signedInUser?.uid;
    if (uid == null) return;
    for (final Map<String, dynamic> p in widget.products) {
      final raw = p['p_wishlist'];
      if (raw is List && raw.contains(uid)) _wishlisted.add('${p['_id']}');
    }
  }

  /// The pill row is built from what the catalogue actually holds: the
  /// subcategory when a product has one, otherwise its category. A demo shop
  /// with a single category would otherwise show one lonely chip.
  static String _group(Map<String, dynamic> p) {
    final String sub = '${p['p_subcategory'] ?? ''}'.trim();
    if (sub.isNotEmpty) return sub;
    return '${p['p_category'] ?? ''}'.trim();
  }

  List<String> get _categories {
    final List<String> out = [tr('All')];
    for (final Map<String, dynamic> p in widget.products) {
      final String c = _group(p);
      if (c.isNotEmpty && !out.contains(c)) out.add(c);
    }
    return out;
  }

  List<Map<String, dynamic>> get _visible {
    final List<String> cats = _categories;
    if (_category <= 0 || _category >= cats.length) return widget.products;
    final String cat = cats[_category];
    return widget.products.where((p) => _group(p) == cat).toList();
  }

  Future<void> _toggleWish(Map<String, dynamic> product) async {
    final String id = '${product['_id'] ?? ''}';
    if (id.isEmpty) return;
    final user = signedInUser;
    if (user == null) {
      if (widget.interactive) {
        _snack(tr('Sign in to save favourites'));
        Get.to(() => const LoginScreen());
      }
      return;
    }
    final bool wasSaved = _wishlisted.contains(id);
    setState(() {
      if (wasSaved) {
        _wishlisted.remove(id);
      } else {
        _wishlisted.add(id);
      }
    });
    try {
      await fireStore.collection(productsCollection).doc(id).update({
        'p_wishlist': wasSaved
            ? FieldValue.arrayRemove([user.uid])
            : FieldValue.arrayUnion([user.uid]),
      });
      if (!wasSaved) _snack(tr('Saved to favourites'));
    } catch (_) {
      if (mounted) {
        setState(() {
          if (wasSaved) {
            _wishlisted.add(id);
          } else {
            _wishlisted.remove(id);
          }
        });
      }
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _open(Map<String, dynamic> product) {
    if (!widget.interactive) return;
    Get.to(() => ItemsDetails(
          title: '${product['p_name'] ?? ''}',
          data: product,
        ));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> visible = _visible;
    final List<Map<String, dynamic>> promos =
        widget.featured.isNotEmpty ? widget.featured : widget.products;

    return Scaffold(
      backgroundColor: surfaceColor,
      body: RefreshIndicator(
        color: brandColor,
        onRefresh: widget.onRefresh ?? () async {},
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              floating: true,
              backgroundColor: surfaceColor,
              surfaceTintColor: surfaceColor,
              elevation: 0,
              titleSpacing: 16,
              title: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      gradient: Ordbek.brandGradient,
                      borderRadius: BorderRadius.all(Radius.circular(11)),
                    ),
                    child: const Icon(Icons.shopping_bag_rounded,
                        color: whiteColor, size: 19),
                  ),
                  10.widthBox,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Ordbek',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Ordbek.title.copyWith(fontSize: 17),
                        ),
                        Text(
                          widget.greeting.isEmpty
                              ? tr('Everything you need, delivered')
                              : tr('Welcome back'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Ordbek.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                _CartAction(interactive: widget.interactive),
                8.widthBox,
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 4),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) {
                    if (!widget.interactive || value.trim().isEmpty) return;
                    Get.to(() => SearchScreen(title: value.trim()));
                  },
                  decoration: InputDecoration(
                    hintText: tr('Search for a product'),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: fontGrey, size: 20),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.tune_rounded,
                          color: brandColor, size: 20),
                      onPressed: () {
                        if (!widget.interactive) return;
                        Get.to(() => const CategoryBrowserShortcut());
                      },
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  ),
                ),
              ),
            ),
            if (widget.loading)
              SliverToBoxAdapter(child: _loadingBlock())
            else ...[
              SliverToBoxAdapter(
                child: PromoCarousel(
                  items: promos.take(4).toList(),
                  onTap: _open,
                ),
              ),
              SliverToBoxAdapter(
                child: SectionHeader(title: tr('Shop by category')),
              ),
              SliverToBoxAdapter(
                child: CategoryPills(
                  items: _categories,
                  selected: _category,
                  onSelected: (i) => setState(() => _category = i),
                ),
              ),
              if (widget.featured.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: SectionHeader(
                    title: tr('Featured today'),
                    actionLabel: tr('See all'),
                    onAction: () => setState(() => _category = 0),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 236,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding:
                          const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12),
                      itemCount: widget.featured.length,
                      separatorBuilder: (_, __) => 12.widthBox,
                      itemBuilder: (context, i) {
                        final Map<String, dynamic> p = widget.featured[i];
                        return SizedBox(
                          width: 168,
                          child: ProductCard(
                            data: p,
                            heroPrefix: 'featured',
                            wishlisted:
                                _wishlisted.contains('${p['_id'] ?? ''}'),
                            onWish: () => _toggleWish(p),
                            onTap: () => _open(p),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
              SliverToBoxAdapter(
                child: SectionHeader(title: tr('All products')),
              ),
              if (visible.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: tr('Nothing here yet'),
                      subtitle: tr('New products land here soon.'),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 24),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: 0.63,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final Map<String, dynamic> p = visible[i];
                        return ProductCard(
                          data: p,
                          wishlisted:
                              _wishlisted.contains('${p['_id'] ?? ''}'),
                          onWish: () => _toggleWish(p),
                          onTap: () => _open(p),
                        );
                      },
                      childCount: visible.length,
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: Text(
                    tr('Shop Demo Store'),
                    textAlign: TextAlign.center,
                    style: Ordbek.caption,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _loadingBlock() {
    return Column(
      children: [
        const SizedBox(
          height: 200,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Skeleton(
              child: SkeletonBox(
                width: double.infinity,
                height: double.infinity,
                radius: 18,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 236,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            itemCount: 3,
            separatorBuilder: (_, __) => 12.widthBox,
            itemBuilder: (_, __) => const SizedBox(
              width: 168,
              child: ProductCardSkeleton(),
            ),
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.63,
          children: List.generate(
            4,
            (_) => const ProductCardSkeleton(),
          ),
        ),
      ],
    );
  }
}

/// Cart button in the header, with a live count when someone is signed in.
class _CartAction extends StatelessWidget {
  const _CartAction({required this.interactive});

  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final user = signedInUser;
    if (user == null) {
      return IconButton(
        tooltip: tr('Cart'),
        icon: const Icon(Icons.shopping_cart_outlined, color: inkColor),
        onPressed: () => interactive ? Get.to(() => const CartScreen()) : null,
      );
    }
    return StreamBuilder(
      stream: FireStoreServices.getCart(user.uid),
      builder: (context, snapshot) {
        final int count =
            snapshot.hasData ? (snapshot.data as QuerySnapshot).docs.length : 0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              tooltip: tr('Cart'),
              icon: const Icon(Icons.shopping_cart_outlined, color: inkColor),
              onPressed: () => interactive ? Get.to(() => const CartScreen()) : null,
            ),
            if (count > 0)
              PositionedDirectional(
                end: 4,
                top: 4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: Ordbek.pillRadius,
                  ),
                  child: Text(
                    '$count',
                    style: Ordbek.caption.copyWith(
                      color: inkColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Placeholder target for the filter button until the category screen is
/// opened directly. Keeps the header honest instead of pretending to filter.
class CategoryBrowserShortcut extends StatelessWidget {
  const CategoryBrowserShortcut({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: AppBar(title: Text(tr('Browse'))),
      body: const EmptyState(
        icon: Icons.grid_view_rounded,
        title: 'Browse the shop from the categories tab',
      ),
    );
  }
}
