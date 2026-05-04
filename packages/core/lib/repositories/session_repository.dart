import '../domain/review.dart';
import '../domain/session.dart';
import '../domain/session_record.dart';
import '../domain/session_result.dart';

abstract interface class SessionRepository {
  Future<void> saveSession(Session session);

  Future<void> updateSession(Session session);

  Future<void> saveResult(SessionResult result);

  Future<void> saveReview(Review review);

  Future<SessionRecord?> findSessionById(String id);

  Future<List<SessionRecord>> listSessions({int limit = 100});
}
