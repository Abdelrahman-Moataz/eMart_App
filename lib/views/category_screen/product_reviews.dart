import 'package:emart/consts/consts.dart';
import 'package:emart/controllers/review_controller.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/dates.dart';
import 'package:emart/services/reviews.dart';
import 'package:emart/theme/ordbek.dart';
import 'package:emart/views/auth_screen/login_screen.dart';
import 'package:emart/widgets_common/review_sheet.dart';

/// The stars under the product name.
///
/// They show the real average of the reviews, and when nobody has rated the
/// product yet they say so instead of pretending the product was rated badly.
/// Tapping them is how a shopper rates the product, or changes the rating they
/// already gave.
class ProductRating extends StatelessWidget {
  final String productId;
  final String vendorId;

  /// The old single-field rating, used only when there are no reviews at all,
  /// so products that already carry a number keep showing it.
  final double? fallback;

  const ProductRating({
    Key? key,
    required this.productId,
    required this.vendorId,
    this.fallback,
  }) : super(key: key);

  Future<void> _rate(BuildContext context, ReviewController controller) async {
    if (auth.currentUser == null) {
      VxToast.show(context, msg: tr('Sign in to rate this product'));
      Get.to(() => const LoginScreen());
      return;
    }
    final Review? mine = await controller.mine(productId);
    if (!context.mounted) return;
    await showReviewSheet(
      context,
      initialRating: mine?.rating ?? 0,
      initialComment: mine?.comment ?? '',
      save: (int rating, String comment) => controller.save(
        productId: productId,
        vendorId: vendorId,
        rating: rating,
        comment: comment,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ReviewController controller = Get.put(ReviewController());
    return StreamBuilder<List<Review>>(
      stream: controller.watch(productId),
      builder: (BuildContext context, AsyncSnapshot<List<Review>> snapshot) {
        final List<Review> reviews = snapshot.data ?? const <Review>[];
        final double? average = averageRating(reviews) ?? fallback;
        final String label = reviews.isEmpty
            ? tr('No ratings yet. Tap the stars to be the first.')
            : '${ratingText(average ?? 0)} · ${reviews.length} ${tr('ratings')}';
        return InkWell(
          onTap: () => _rate(context, controller),
          child: Row(
            children: [
              VxRating(
                isSelectable: false,
                value: average ?? 0,
                onRatingUpdate: (value) {},
                normalColor: textfieldGrey,
                selectionColor: golden,
                count: 5,
                size: 25,
                maxRating: 5,
              ),
              8.widthBox,
              Expanded(
                // Arabic reads from the right; a plain Text keeps the line
                // hugging that edge instead of the box's left side.
                child: Text(
                  label,
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: Ordbek.font,
                    fontSize: 13,
                    height: 1.35,
                    color: fontGrey,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// What shoppers wrote under the product. Draws nothing when there is nothing
/// written yet, because the stars above already say so.
class ProductReviews extends StatelessWidget {
  final String productId;

  const ProductReviews({Key? key, required this.productId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final ReviewController controller = Get.put(ReviewController());
    return StreamBuilder<List<Review>>(
      stream: controller.watch(productId),
      builder: (BuildContext context, AsyncSnapshot<List<Review>> snapshot) {
        // Nothing to show yet, or the rule is not live: either way the stars
        // above already say there are no ratings, so this draws nothing rather
        // than an error that looks like a broken screen.
        if (snapshot.hasError) return const SizedBox.shrink();
        final List<Review> reviews = snapshot.data ?? const <Review>[];
        if (reviews.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            20.heightBox,
            tr('Reviews').text.size(16).fontFamily(bold).color(darkFontGrey).make(),
            10.heightBox,
            ...reviews.map((Review review) => _ReviewTile(review: review)),
          ],
        );
      },
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final Review review;

  const _ReviewTile({required this.review});

  @override
  Widget build(BuildContext context) {
    final String date = formatDate(review.createdOn);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: whiteColor,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(color: Color(0x11000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: (review.name.isEmpty ? tr('A shopper') : review.name)
                    .text
                    .fontFamily(semibold)
                    .color(darkFontGrey)
                    .make(),
              ),
              VxRating(
                isSelectable: false,
                value: review.rating.toDouble(),
                onRatingUpdate: (value) {},
                normalColor: textfieldGrey,
                selectionColor: golden,
                count: 5,
                size: 16,
                maxRating: 5,
              ),
            ],
          ),
          if (date.isNotEmpty) ...[
            2.heightBox,
            date.text.color(fontGrey).size(11).make(),
          ],
          if (review.comment.isNotEmpty) ...[
            6.heightBox,
            review.comment.text.color(darkFontGrey).make(),
          ],
        ],
      ),
    );
  }
}
