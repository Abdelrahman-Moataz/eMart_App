// Ratings and reviews: one per shopper per product, a real average, and a
// sheet that will not save without stars.

import 'package:emart/services/reviews.dart';
import 'package:emart/widgets_common/review_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Review _review(int rating, {String name = 'Shopper', String comment = ''}) {
  return Review(
    id: 'p_$rating',
    productId: 'p',
    uid: 'u$rating',
    name: name,
    rating: rating,
    comment: comment,
  );
}

Widget _opener(Future<String?> Function(int, String) save,
    {int initialRating = 0, String initialComment = ''}) {
  return MaterialApp(
    home: Builder(
      builder: (BuildContext context) => Scaffold(
        body: TextButton(
          onPressed: () => showDialog<bool>(
            context: context,
            builder: (_) => ReviewSheet(
              save: save,
              initialRating: initialRating,
              initialComment: initialComment,
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
}

void main() {
  test('a review id ties one shopper to one product', () {
    expect(reviewId('abc', 'uid1'), 'abc_uid1');
    expect(reviewId('abc', 'uid1'), reviewId('abc', 'uid1'));
    expect(reviewId('abc', 'uid1') == reviewId('abc', 'uid2'), isFalse);
  });

  test('a rating reads as a whole number from either shape', () {
    expect(ratingFrom(4), 4);
    expect(ratingFrom('5'), 5);
    expect(ratingFrom(3.0), 3);
    expect(ratingFrom('2.0'), 2);
    expect(ratingFrom(''), 0);
    expect(ratingFrom(null), 0);
  });

  test('no reviews means no average, not zero stars', () {
    expect(averageRating(const <Review>[]), isNull);
  });

  test('the average is the mean of the ratings', () {
    expect(averageRating(<Review>[_review(5), _review(4)]), 4.5);
    expect(averageRating(<Review>[_review(5), _review(5), _review(4)]), closeTo(4.67, 0.01));
    expect(ratingText(averageRating(<Review>[_review(5), _review(4)])!), '4.5');
    expect(ratingText(averageRating(<Review>[_review(4)])!), '4.0');
  });

  testWidgets('the sheet sends the stars and the comment',
      (WidgetTester tester) async {
    int? sentRating;
    String? sentComment;
    await tester.pumpWidget(_opener((int rating, String comment) async {
      sentRating = rating;
      sentComment = comment;
      return null;
    }));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('review-star-4')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('review-comment')), 'Good value');
    await tester.tap(find.byKey(const Key('review-send')));
    await tester.pumpAndSettle();

    expect(sentRating, 4);
    expect(sentComment, 'Good value');
    expect(find.byKey(const Key('review-comment')), findsNothing);
  });

  testWidgets('without stars it says so and sends nothing',
      (WidgetTester tester) async {
    int calls = 0;
    await tester.pumpWidget(_opener((int rating, String comment) async {
      calls++;
      return null;
    }));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('review-send')));
    await tester.pumpAndSettle();

    expect(calls, 0);
    expect(find.text('Pick a rating from one to five stars'), findsOneWidget);
    expect(find.byKey(const Key('review-comment')), findsOneWidget);
  });

  testWidgets('a failed save stays on the sheet in one sentence',
      (WidgetTester tester) async {
    await tester.pumpWidget(_opener(
        (int rating, String comment) async => 'You do not have access to this. Sign in again.'));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('review-star-3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('review-send')));
    await tester.pumpAndSettle();

    expect(find.text('You do not have access to this. Sign in again.'), findsOneWidget);
    expect(find.byKey(const Key('review-comment')), findsOneWidget);
  });

  testWidgets('an existing review opens on what the shopper already wrote',
      (WidgetTester tester) async {
    int? sentRating;
    await tester.pumpWidget(_opener(
      (int rating, String comment) async {
        sentRating = rating;
        return null;
      },
      initialRating: 2,
      initialComment: 'Arrived late',
    ));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Arrived late'), findsOneWidget);
    expect(find.text('Your rating'), findsOneWidget);

    await tester.tap(find.byKey(const Key('review-send')));
    await tester.pumpAndSettle();
    expect(sentRating, 2);
  });
}
