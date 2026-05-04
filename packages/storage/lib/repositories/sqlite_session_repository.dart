import 'package:prompt_trace_core/core.dart';

import '../dao/result_dao.dart';
import '../dao/review_dao.dart';
import '../dao/session_dao.dart';
import '../database/prompt_trace_database.dart';

final class SqliteSessionRepository implements SessionRepository {
  SqliteSessionRepository(PromptTraceDatabase database)
    : _sessionDao = SessionDao(database),
      _resultDao = ResultDao(database),
      _reviewDao = ReviewDao(database);

  final SessionDao _sessionDao;
  final ResultDao _resultDao;
  final ReviewDao _reviewDao;

  @override
  Future<void> saveSession(Session session) {
    return _sessionDao.insertSession(session);
  }

  @override
  Future<void> updateSession(Session session) {
    return _sessionDao.updateSession(session);
  }

  @override
  Future<void> saveResult(SessionResult result) {
    return _resultDao.insertResult(result);
  }

  @override
  Future<void> saveReview(Review review) {
    return _reviewDao.insertReview(review);
  }

  @override
  Future<SessionRecord?> findSessionById(String id) {
    return _sessionDao.findSessionById(id);
  }

  @override
  Future<List<SessionRecord>> listSessions({int limit = 100}) {
    return _sessionDao.listRecentSessions(limit: limit);
  }
}
