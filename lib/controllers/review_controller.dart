import 'package:emart/consts/consts.dart';
import 'package:emart/l10n/tr.dart';
import 'package:emart/services/data_errors.dart';
import 'package:emart/services/reviews.dart';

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
    final user = auth.currentUser;
    if (user == null) return null;
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await fireStore
          .collection(reviewsCollection)
          .doc(reviewId(productId, user.uid))
          .get();
      return reviewFromDoc(doc);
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
    final user = auth.currentUser;
    if (user == null) return tr('Sign in to rate this product');
    if (rating < 1 || rating > 5) return tr('Pick a rating from one to five stars');
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          fireStore.collection(reviewsCollection).doc(reviewId(productId, user.uid));
      final DocumentSnapshot<Map<String, dynamic>> existing = await ref.get();
      await ref.set(<String, dynamic>{
        'product_id': productId,
        'vendor_id': vendorId,
        'order_by': user.uid,
        'name': '${currentUser?.displayName ?? ''}'.trim().isEmpty
            ? '${user.email ?? ''}'.split('@').first
            : '${user.displayName}',
        'rating': rating,
        'comment': comment.trim(),
        if (!existing.exists) 'created_on': FieldValue.serverTimestamp(),
        'updated_on': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return null;
    } catch (e) {
      // Until the reviews rule is published in the console, every save is
      // refused. Say that in a sentence a shopper can act on, instead of the
      // generic "you do not have access".
      if ('${e}'.toLowerCase().contains('permission-denied')) {
        debugPrint('review save: $e');
        return tr('Ratings are not available right now. Please try again later.');
      }
      return friendlyDataError(e);
    }
  }
}
