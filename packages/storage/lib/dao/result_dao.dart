import 'package:prompt_trace_core/core.dart';
import 'package:sqlite3/sqlite3.dart';

import '../database/prompt_trace_database.dart';
import 'row_converters.dart';

final class ResultDao {
  ResultDao(PromptTraceDatabase database) : _sqlite = database.sqlite;

  final Database _sqlite;

  Future<void> insertResult(SessionResult result) async {
    _sqlite.execute(
      '''
      INSERT OR IGNORE INTO results (
        id,
        session_id,
        response_text,
        input_tokens,
        output_tokens,
        final_status,
        git_diff,
        changed_files_json,
        untracked_files_json,
        file_stats_json,
        captured_commands_json,
        reliability,
        created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        result.id,
        result.sessionId,
        result.responseText,
        result.tokenUsage.inputTokens,
        result.tokenUsage.outputTokens,
        result.finalStatus,
        result.gitDiff,
        encodeStringList(result.changedFiles),
        encodeStringList(result.untrackedFiles),
        encodeFileStats(result.fileStats),
        encodeCapturedCommands(result.capturedCommands),
        result.reliability.name,
        encodeDateTime(result.createdAt),
      ],
    );
  }

  Future<SessionResult?> findBySessionId(String sessionId) async {
    final rows = _sqlite.select(
      '''
      SELECT *
      FROM results
      WHERE session_id = ?
      ORDER BY created_at DESC
      LIMIT 1
      ''',
      [sessionId],
    );

    if (rows.isEmpty) {
      return null;
    }

    return resultFromRow(rows.single);
  }
}
