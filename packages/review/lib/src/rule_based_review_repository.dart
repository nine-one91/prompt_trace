import 'package:prompt_trace_core/core.dart';

import 'review_engine.dart';
import 'review_language.dart';

final class RuleBasedReviewRepository implements ReviewRepository {
  const RuleBasedReviewRepository({
    ReviewEngine? reviewEngine,
    this.language = ReviewLanguage.english,
  }) : _reviewEngine = reviewEngine;

  final ReviewEngine? _reviewEngine;
  final ReviewLanguage language;

  @override
  Future<Review> createReview({
    required Session session,
    required SessionResult result,
  }) async {
    final reviewEngine = _reviewEngine ?? ReviewEngine(language: language);

    return reviewEngine.review(session: session, result: result);
  }
}
