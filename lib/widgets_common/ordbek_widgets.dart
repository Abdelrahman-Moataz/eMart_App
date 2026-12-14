import 'dart:async';

import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/image_helper.dart';
import 'package:emart/services/product_fields.dart';
import 'package:emart/services/money.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/services/data_errors.dart';

/// Small pieces the shop is built from: skeletons, cards, the promo carousel,
/// category pills and the wishlist heart. Kept together so every screen looks
/// like the same shop.

// ---------------------------------------------------------------- skeletons
class Skeleton extends StatefulWidget {
  const Skeleton({Key? key, required this.child}) : super(key: key);

  final Widget child;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      ),
      child: widget.child,
    );
  }
}

/// A grey block with the shape of the thing that is still loading.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    Key? key,
    this.width,
    this.height = 14,
    this.radius = 10,
  }) : super(key: key);

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE6EAEA),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Container(
        decoration: BoxDecoration(
          color: whiteColor,
          borderRadius: Ordbek.cardRadius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: SkeletonBox(
                width: double.infinity,
                height: double.infinity,
                radius: 18,
              ),
            ),
            12.heightBox,
            const SkeletonBox(width: 120, height: 12),
            8.heightBox,
            const SkeletonBox(width: 70, height: 12),
            12.heightBox,
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------- wish heart
class WishHeart extends StatefulWidget {
  const WishHeart({
    Key? key,
    required this.active,
    required this.onTap,
    this.size = 18,
  }) : super(key: key);

  final bool active;
  final VoidCallback onTap;
  final double size;

  @override
  State<WishHeart> createState() => _WishHeartState();
}

class _WishHeartState extends State<WishHeart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _press() {
    _controller.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _press,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onBrand.withOpacity(0.92),
          shape: BoxShape.circle,
          boxShadow: Ordbek.softShadow,
        ),
        child: ScaleTransition(
          scale: TweenSequence<double>([
            TweenSequenceItem(
              tween: Tween(begin: 1.0, end: 1.45)
                  .chain(CurveTween(curve: Curves.easeOut)),
              weight: 45,
            ),
            TweenSequenceItem(
              tween: Tween(begin: 1.45, end: 1.0)
                  .chain(CurveTween(curve: Curves.elasticOut)),
              weight: 55,
            ),
          ]).animate(_controller),
          child: Icon(
            widget.active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: widget.size,
            color: widget.active ? brandColor : fontGrey,
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- product card
class ProductCard extends StatefulWidget {
  const ProductCard({
    Key? key,
    required this.data,
    required this.onTap,
    this.wishlisted = false,
    this.onWish,
    this.heroPrefix = 'product',
  }) : super(key: key);

  final Map<String, dynamic> data;
  final VoidCallback onTap;
  final bool wishlisted;
  final VoidCallback? onWish;
  final String heroPrefix;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  /// True while a finger is on the card, so it dips a little and comes back.
  bool _down = false;

  void _setDown(bool value) {
    if (_down == value) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> data = widget.data;
    final String name = '${data['p_name'] ?? data['name'] ?? ''}';
    final String heroTag = 'product-${data['_id'] ?? name}';

    return AnimatedScale(
      scale: _down ? 0.965 : 1,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => _setDown(true),
          onTapUp: (_) => _setDown(false),
          onTapCancel: () => _setDown(false),
          borderRadius: Ordbek.cardRadius,
          child: Container(
            decoration: BoxDecoration(
              color: whiteColor,
              borderRadius: Ordbek.cardRadius,
              boxShadow: Ordbek.softShadow,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: heroTag,
                        child: productImage(data,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover),
                      ),
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: WishHeart(
                          active: widget.wishlisted,
                          onTap: widget.onWish ?? () {},
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Ordbek.body.copyWith(
                          color: inkColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      6.heightBox,
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              productMoney(data),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Ordbek.price,
                            ),
                          ),
                          if (productStock(data) > 0 && productStock(data) <= 5)
                            Text(
                              '${tr('Only')} ${productStock(data)} ${tr('left')}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: redColor),
                            ),
                        ],
                      ),
                    ],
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

// ------------------------------------------------------------- section head
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    Key? key,
    required this.title,
    this.actionLabel,
    this.onAction,
  }) : super(key: key);

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 10),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Ordbek.title)),
          if (actionLabel != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                actionLabel!,
                style: Ordbek.caption.copyWith(
                  color: brandColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ carousel
class PromoCarousel extends StatefulWidget {
  const PromoCarousel({
    Key? key,
    required this.items,
    required this.onTap,
    this.height = 190,
  }) : super(key: key);

  final List<Map<String, dynamic>> items;
  final void Function(Map<String, dynamic> item) onTap;
  final double height;

  @override
  State<PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<PromoCarousel> {
  final PageController _page = PageController(viewportFraction: 0.92);
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    if (widget.items.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_page.hasClients) return;
      final int next = (_index + 1) % widget.items.length;
      _page.animateToPage(
        next,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return 0.heightBox;

    return Column(
      children: [
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _page,
            itemCount: widget.items.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) {
              final Map<String, dynamic> item = widget.items[i];
              final String title = '${item['p_name'] ?? ''}';
              final String sub = '${item['p_subcategory'] ?? item['p_category'] ?? ''}';
              return Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 12),
                child: GestureDetector(
                  onTap: () => widget.onTap(item),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: Ordbek.cardRadius,
                      boxShadow: Ordbek.liftShadow,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        productImage(item,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover),
                        const DecoratedBox(
                          decoration: BoxDecoration(gradient: Ordbek.imageFade),
                        ),
                        PositionedDirectional(
                          start: 16,
                          end: 16,
                          bottom: 14,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  borderRadius: Ordbek.pillRadius,
                                ),
                                child: Text(
                                  tr('Featured'),
                                  style: Ordbek.caption.copyWith(
                                    color: inkColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              8.heightBox,
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Ordbek.title.copyWith(
                                  color: onBrand,
                                  fontSize: 20,
                                ),
                              ),
                              if (sub.isNotEmpty)
                                Text(
                                  sub,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Ordbek.caption
                                      .copyWith(color: onBrand.withOpacity(0.85)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.items.length, (i) {
            final bool active = i == _index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 20 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: active ? brandColor : const Color(0xFFCBD6D4),
                borderRadius: Ordbek.pillRadius,
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------- chips
class CategoryPills extends StatelessWidget {
  const CategoryPills({
    Key? key,
    required this.items,
    required this.selected,
    required this.onSelected,
  }) : super(key: key);

  final List<String> items;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return 0.heightBox;
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
        itemCount: items.length,
        separatorBuilder: (_, __) => 8.widthBox,
        itemBuilder: (context, i) {
          final bool active = i == selected;
          return GestureDetector(
            onTap: () => onSelected(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? brandColor : whiteColor,
                borderRadius: Ordbek.pillRadius,
                boxShadow: active ? Ordbek.liftShadow : Ordbek.softShadow,
              ),
              child: Text(
                tr(items[i]),
                style: Ordbek.caption.copyWith(
                  color: active ? whiteColor : darkFontGrey,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// -------------------------------------------------------------- empty state
class EmptyState extends StatelessWidget {
  const EmptyState({
    Key? key,
    required this.icon,
    required this.title,
    this.subtitle,
  }) : super(key: key);

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: const BoxDecoration(
                color: brandSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: brandColor, size: 34),
            ),
            14.heightBox,
            Text(title, textAlign: TextAlign.center, style: Ordbek.title),
            if (subtitle != null) ...[
              6.heightBox,
              Text(subtitle!, textAlign: TextAlign.center, style: Ordbek.body),
            ],
          ],
        ),
      ),
    );
  }
}

/// What a screen shows when its data could not be read.
///
/// Without this, a failed read and a slow read looked the same: a spinner that
/// never stopped. The reason is printed so a screenshot says what went wrong.
class LoadFailed extends StatelessWidget {
  const LoadFailed({Key? key, this.error, this.onRetry, this.title})
      : super(key: key);

  final Object? error;
  final VoidCallback? onRetry;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_rounded, size: 40, color: fontGrey),
            12.heightBox,
            Text(
              title ?? tr('Could not load this'),
              textAlign: TextAlign.center,
              style: Ordbek.title.copyWith(fontSize: 16),
            ),
            if (error != null) ...[
              8.heightBox,
              Text(
                friendlyDataError(error!),
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: Ordbek.caption.copyWith(color: fontGrey),
              ),
            ],
            if (onRetry != null) ...[
              12.heightBox,
              // A filled pill, not coloured text: this button lands on the
              // brand gradient on some screens and on a card on others, and
              // teal text on the teal backdrop is invisible.
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: const Color(0xFF0F1B1A),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  shape: const RoundedRectangleBorder(
                      borderRadius: Ordbek.pillRadius),
                ),
                child: Text(tr('Try again'),
                    style: Ordbek.caption.copyWith(
                        color: const Color(0xFF0F1B1A),
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A row that looks like an order while the shop is still answering.
class RowSkeleton extends StatelessWidget {
  const RowSkeleton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: whiteColor,
          borderRadius: Ordbek.cardRadius,
        ),
        child: Row(
          children: [
            SkeletonBox(width: 44, height: 44, radius: 22),
            12.widthBox,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 140, height: 12),
                  SizedBox(height: 8),
                  SkeletonBox(width: 90, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ListSkeleton extends StatelessWidget {
  ListSkeleton({Key? key, this.rows = 4}) : super(key: key);
  final int rows;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
      physics: NeverScrollableScrollPhysics(),
      itemCount: rows,
      itemBuilder: (_, __) => RowSkeleton(),
    );
  }
}

/// A card that dips a little while a finger is on it.
class PressCard extends StatefulWidget {
  PressCard({
    Key? key,
    required this.child,
    this.onTap,
    this.color,
    this.padding = const EdgeInsets.all(12),
  }) : super(key: key);

  final Widget child;
  final VoidCallback? onTap;

  /// Null means the card colour of the theme in use.
  final Color? color;
  final EdgeInsets padding;

  @override
  State<PressCard> createState() => _PressCardState();
}

class _PressCardState extends State<PressCard> {
  bool _down = false;

  void _set(bool value) {
    if (_down == value) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _down ? 0.97 : 1,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOut,
      child: Material(
        color: widget.color ?? whiteColor,
        borderRadius: Ordbek.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
  }
}
