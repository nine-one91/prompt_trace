import 'package:prompt_trace_core/core.dart';

import 'review_engine.dart';

final class RuleBasedReviewRepository implements ReviewRepository {
  const RuleBasedReviewRepository({
    ReviewEngine reviewEngine = const ReviewEngine(),
  }) : _reviewEngine = reviewEngine;

  final ReviewEngine _reviewEngine;

  @override
  Future<Review> createReview({
    required Session session,
    required SessionResult result,
  }) async {
    return _reviewEngine.review(session: session, result: result);
  }
}
