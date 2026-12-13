import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emart/consts/consts.dart';
import 'package:emart/services/dates.dart';
import 'package:emart/services/doc.dart';
import 'package:emart/services/store.dart';

/// One shopper's rating and comment on one product.
class Review {
  final String id;
  final String productId;
  final String uid;
  final String name;
  final int rating;
  final String comment;
  final DateTime? createdOn;

  const Review({
    required this.id,
    required this.productId,
    required this.uid,
    required this.name,
    required this.rating,
    required this.comment,
    this.createdOn,
  });
}

/// The document id ties a review to one shopper and one product, so a shopper
/// who rates again replaces their own review instead of adding a second one.
String reviewId(String productId, String uid) => '${productId}_$uid';

/// A review from a stored document, or null when the document cannot be read
/// as one. A half-written or hand-edited document is skipped rather than
/// breaking the whole list.
Review? reviewFromDoc(dynamic doc) {
  final Map<String, dynamic>? data = docData(doc);
  if (data == null) return null;
  final int rating = ratingFrom(data['rating']);
  if (rating < 1 || rating > 5) return null;
  return Review(
    id: '${data['id'] ?? docField(doc, 'id') ?? ''}',
    productId: '${data['product_id'] ?? ''}',
    uid: '${data['order_by'] ?? ''}',
    name: '${data['name'] ?? ''}'.trim(),
    rating: rating,
    comment: '${data['comment'] ?? ''}'.trim(),
    createdOn: asDateTime(data['created_on']),
  );
}

/// A review from a plain row, or null when the row cannot be read as one.
Review? reviewFromRow(Map<String, dynamic> data) {
  final int rating = ratingFrom(data['rating']);
  if (rating < 1 || rating > 5) return null;
  return Review(
    id: '${data['id'] ?? ''}',
    productId: '${data['product_id'] ?? ''}',
    uid: '${data['order_by'] ?? ''}',
    name: '${data['name'] ?? ''}'.trim(),
    rating: rating,
    comment: '${data['comment'] ?? ''}'.trim(),
    createdOn: asDateTime(data['created_on']),
  );
}

/// A rating as a whole number from 1 to 5, from whatever the database stored:
/// a number, a decimal or text. Anything else is 0, which the caller treats as
/// "no rating".
int ratingFrom(dynamic raw) {
  if (raw is int) return raw;
  if (raw is double) return raw.round();
  if (raw is String) {
    final String text = raw.trim();
    final int dot = text.indexOf('.');
    return int.tryParse(dot < 0 ? text : text.substring(0, dot)) ?? 0;
  }
  return 0;
}

/// The average of the reviews, or null when nobody has rated the product yet.
/// Null is not zero: the screen says "no ratings yet" rather than pretending
/// the product was rated badly.
double? averageRating(Iterable<Review> reviews) {
  int total = 0;
  int count = 0;
  for (final Review review in reviews) {
    total += review.rating;
    count++;
  }
  return count == 0 ? null : total / count;
}

/// 4.3, or 4.0 - one decimal, the way a shop shows a rating.
String ratingText(double value) => value.toStringAsFixed(1);

/// Where the reviews come from.
///
/// The app reads Firestore. Widget tests replace [watch] with a stream of plain
/// reviews, so a product screen can be pumped without a Firebase app, the same
/// way the seller app swaps its StoreApi.
class ReviewsSource {
  static Stream<List<Review>> Function(String productId) watch = _fromStore;

  static Stream<List<Review>> _fromStore(String productId) {
    return Store.reviewsOf(productId).map((List<Map<String, dynamic>> rows) =>
        rows.map(reviewFromRow).whereType<Review>().toList());
  }
}
