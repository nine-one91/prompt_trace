import 'package:prompt_trace_core/core.dart';
import 'package:sqlite3/sqlite3.dart' hide Session;

import '../database/prompt_trace_database.dart';
import 'result_dao.dart';
import 'review_dao.dart';
import 'row_converters.dart';

final class SessionDao {
  SessionDao(PromptTraceDatabase database)
    : _sqlite = database.sqlite,
      _resultDao = ResultDao(database),
      _reviewDao = ReviewDao(database);

  final Database _sqlite;
  final ResultDao _resultDao;
  final ReviewDao _reviewDao;

  Future<void> insertSession(Session session) async {
    final startedAt = encodeDateTime(session.startedAt);

    _sqlite.execute(
      '''
      INSERT OR IGNORE INTO sessions (
        id,
        provider,
        model,
        prompt,
        repo_path,
        branch,
        started_at,
        ended_at,
        latency_ms,
        status,
        error_message,
        baseline_commit,
        baseline_status,
        baseline_dirty,
        metadata_json,
        created_at,
        updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        session.id,
        session.provider,
        session.model,
        session.prompt,
        session.repoPath,
        session.branch,
        startedAt,
        session.endedAt == null ? null : encodeDateTime(session.endedAt!),
        session.latencyMs,
        session.status.name,
        session.errorMessage,
        session.baselineCommit,
        session.baselineStatus,
        session.baselineDirty ? 1 : 0,
        encodeMetadata(session.metadata),
        startedAt,
        startedAt,
      ],
    );
  }

  Future<void> updateSession(Session session) async {
    final updatedAt = encodeDateTime(session.endedAt ?? session.startedAt);

    _sqlite.execute(
      '''
      UPDATE sessions
      SET provider = ?,
          model = ?,
          prompt = ?,
          repo_path = ?,
          branch = ?,
          started_at = ?,
          ended_at = ?,
          latency_ms = ?,
          status = ?,
          error_message = ?,
          baseline_commit = ?,
          baseline_status = ?,
          baseline_dirty = ?,
          metadata_json = ?,
          updated_at = ?
      WHERE id = ?
      ''',
      [
        session.provider,
        session.model,
        session.prompt,
        session.repoPath,
        session.branch,
        encodeDateTime(session.startedAt),
        session.endedAt == null ? null : encodeDateTime(session.endedAt!),
        session.latencyMs,
        session.status.name,
        session.errorMessage,
        session.baselineCommit,
        session.baselineStatus,
        session.baselineDirty ? 1 : 0,
        encodeMetadata(session.metadata),
        updatedAt,
        session.id,
      ],
    );
  }

  Future<SessionRecord?> findSessionById(String id) async {
    final rows = _sqlite.select('SELECT * FROM sessions WHERE id = ?', [id]);

    if (rows.isEmpty) {
      return null;
    }

    return _recordFromSession(sessionFromRow(rows.single));
  }

  Future<List<SessionRecord>> listRecentSessions({int limit = 100}) async {
    final rows = _sqlite.select(
      '''
      SELECT *
      FROM sessions
      ORDER BY started_at DESC
      LIMIT ?
      ''',
      [limit],
    );

    final records = <SessionRecord>[];
    for (final row in rows) {
      records.add(await _recordFromSession(sessionFromRow(row)));
    }

    return records;
  }

  Future<SessionRecord> _recordFromSession(Session session) async {
    final result = await _resultDao.findBySessionId(session.id);
    final review = await _reviewDao.findBySessionId(session.id);

    return SessionRecord(session: session, result: result, review: review);
  }
}
