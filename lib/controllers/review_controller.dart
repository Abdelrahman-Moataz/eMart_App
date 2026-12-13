import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/data_errors.dart';
import 'package:emart/services/reviews.dart';
import 'package:emart/services/store.dart';

/// The reviews of one product, and the one write path for adding or changing
/// the shopper's own review.
class ReviewController extends GetxController {
  /// Newest first. A product with no reviews gives an empty list, never an
  /// error, so the screen can say "no ratings yet".
  Stream<List<Review>> watch(String productId) {
    return ReviewsSource.watch(productId).map((List<Review> reviews) {
      final List<Review> sorted = List<Review>.of(reviews);
      sorted.sort((Review a, Review b) {
        final DateTime left = a.createdOn ?? DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime right = b.createdOn ?? DateTime.fromMillisecondsSinceEpoch(0);
        return right.compareTo(left);
      });
      return sorted;
    });
  }

  /// The shopper's own review of this product, or null when they have not
  /// rated it yet. Used to open the sheet on what they already wrote.
  Future<Review?> mine(String productId) async {
    final String? me = Store.uid;
    if (me == null) return null;
    try {
      final List<Map<String, dynamic>> rows = await Store.once(
        (db) => db
            .from('reviews')
            .select()
            .eq('id', reviewId(productId, me))
            .limit(1),
      );
      return rows.isEmpty ? null : reviewFromRow(rows.first);
    } catch (e) {
      debugPrint('review read: $e');
      return null;
    }
  }

  /// Saves the shopper's rating and comment. Returns null when it saved, or one
  /// sentence to show when it did not.
  Future<String?> save({
    required String productId,
    required String vendorId,
    required int rating,
    required String comment,
  }) async {
    final String? me = Store.uid;
    if (me == null) return tr('Sign in to rate this product');
    if (rating < 1 || rating > 5) return tr('Pick a rating from one to five stars');
    try {
      String name = '';
      try {
        final List<Map<String, dynamic>> rows = await Store.once(
          (db) => db.from('profiles').select('name').eq('id', me).limit(1),
        );
        name = rows.isEmpty ? '' : '${rows.first['name'] ?? ''}'.trim();
      } catch (_) {
        // A missing name is not a reason to lose the review.
      }
      if (name.isEmpty) name = Store.myEmail.split('@').first;
      await Store.saveReview(
        productId: productId,
        name: name,
        rating: rating,
        comment: comment.trim(),
      );
      return null;
    } catch (e) {
      return friendlyDataError(e);
    }
  }
}
