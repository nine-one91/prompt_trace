import '../domain/review.dart';
import '../domain/session.dart';
import '../domain/session_result.dart';

abstract interface class ReviewRepository {
  Future<Review> createReview({
    required Session session,
    required SessionResult result,
  });
}
