import 'package:prompt_trace_core/core.dart';
import 'package:sqlite3/sqlite3.dart';

import '../database/prompt_trace_database.dart';
import 'row_converters.dart';

final class ReviewDao {
  ReviewDao(PromptTraceDatabase database) : _sqlite = database.sqlite;

  final Database _sqlite;

  Future<void> insertReview(Review review) async {
    _sqlite.execute(
      '''
      INSERT OR IGNORE INTO reviews (
        id,
        session_id,
        requirement_score,
        risk_level,
        summary,
        findings_json,
        missing_tests_json,
        prompt_suggestions_json,
        reviewer,
        review_status,
        error_message,
        created_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        review.id,
        review.sessionId,
        review.requirementScore,
        review.riskLevel?.name,
        review.summary,
        encodeReviewFindings(review.findings),
        encodeStringList(review.missingTests),
        encodeStringList(review.promptSuggestions),
        review.reviewer,
        review.status.name,
        review.errorMessage,
        encodeDateTime(review.createdAt),
      ],
    );
  }

  Future<Review?> findBySessionId(String sessionId) async {
    final rows = _sqlite.select(
      '''
      SELECT *
      FROM reviews
      WHERE session_id = ?
      ORDER BY created_at DESC
      LIMIT 1
      ''',
      [sessionId],
    );

    if (rows.isEmpty) {
      return null;
    }

    return reviewFromRow(rows.single);
  }
}
