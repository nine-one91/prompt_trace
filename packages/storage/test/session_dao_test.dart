import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_storage/storage.dart';
import 'package:test/test.dart';

void main() {
  group('storage DAOs', () {
    late PromptTraceDatabase database;
    late SessionDao sessionDao;
    late ResultDao resultDao;
    late ReviewDao reviewDao;

    setUp(() {
      database = PromptTraceDatabase.openInMemory();
      sessionDao = SessionDao(database);
      resultDao = ResultDao(database);
      reviewDao = ReviewDao(database);
    });

    tearDown(() {
      database.close();
    });

    test('inserts a running Session', () async {
      final session = _buildSession();

      await sessionDao.insertSession(session);

      final row = database.sqlite.select('SELECT * FROM sessions').single;
      expect(row['id'], 'session-1');
      expect(row['provider'], 'claude-code');
      expect(row['model'], 'claude-sonnet');
      expect(row['prompt'], 'Create storage schema');
      expect(row['repo_path'], '/workspace/prompt_trace');
      expect(row['branch'], 'main');
      expect(row['started_at'], '2026-05-04T07:00:00.000Z');
      expect(row['status'], 'running');
      expect(row['baseline_commit'], 'abc123');
      expect(row['baseline_status'], '');
      expect(row['baseline_dirty'], 0);
      expect(row['metadata_json'], '{"hook":"session-start"}');
      expect(row['created_at'], '2026-05-04T07:00:00.000Z');
      expect(row['updated_at'], '2026-05-04T07:00:00.000Z');
    });

    test('duplicate Session insert keeps the first row', () async {
      await sessionDao.insertSession(_buildSession());

      await sessionDao.insertSession(
        _buildSession(
          startedAt: DateTime.utc(2026, 5, 4, 8),
          status: SessionStatus.completed,
          baselineDirty: true,
        ),
      );

      final row = database.sqlite.select('SELECT * FROM sessions').single;
      expect(row['started_at'], '2026-05-04T07:00:00.000Z');
      expect(row['status'], 'running');
      expect(row['baseline_status'], '');
      expect(row['baseline_dirty'], 0);
    });

    test('updates a Session to completed with endedAt and latencyMs', () async {
      await sessionDao.insertSession(_buildSession());

      await sessionDao.updateSession(
        _buildSession(
          status: SessionStatus.completed,
          endedAt: DateTime.utc(2026, 5, 4, 7, 1, 2),
          latencyMs: 62000,
        ),
      );

      final row = database.sqlite.select('SELECT * FROM sessions').single;
      expect(row['status'], 'completed');
      expect(row['ended_at'], '2026-05-04T07:01:02.000Z');
      expect(row['latency_ms'], 62000);
      expect(row['updated_at'], '2026-05-04T07:01:02.000Z');
    });

    test('inserts Result without requiring Review', () async {
      final session = _buildSession();
      final result = _buildResult(sessionId: session.id);

      await sessionDao.insertSession(session);
      await resultDao.insertResult(result);

      final record = await sessionDao.findSessionById(session.id);

      expect(record, isNotNull);
      expect(record!.result, isNotNull);
      expect(record.result!.id, 'result-1');
      expect(
        record.result!.responseText,
        'Implemented the storage schema and DAO mapping.',
      );
      expect(record.result!.tokenUsage.inputTokens, 256);
      expect(record.result!.tokenUsage.outputTokens, 128);
      expect(record.result!.changedFiles, [
        'packages/storage/lib/storage.dart',
      ]);
      expect(record.result!.untrackedFiles, [
        'packages/storage/test/session_dao_test.dart',
      ]);
      expect(record.result!.fileStats.modified, 1);
      expect(record.result!.capturedCommands.single.command, 'dart test');
      expect(record.result!.reliability, Reliability.high);
      expect(record.review, isNull);
    });

    test('duplicate Result insert keeps the first row', () async {
      final session = _buildSession();

      await sessionDao.insertSession(session);
      await resultDao.insertResult(_buildResult(sessionId: session.id));
      await resultDao.insertResult(
        _buildResult(
          id: 'result-1',
          sessionId: session.id,
          baselineDirty: true,
        ),
      );

      final record = await sessionDao.findSessionById(session.id);

      expect(record!.result, isNotNull);
      expect(record.result!.reliability, Reliability.high);
      expect(record.result!.changedFiles, [
        'packages/storage/lib/storage.dart',
      ]);
    });

    test('inserts failed Review with errorMessage', () async {
      final session = _buildSession();
      final review = Review.failed(
        id: 'review-1',
        sessionId: session.id,
        errorMessage: 'review engine timed out',
        reviewer: 'rule-checks',
        createdAt: DateTime.utc(2026, 5, 4, 7, 3),
      );

      await sessionDao.insertSession(session);
      await reviewDao.insertReview(review);

      final row = database.sqlite.select('SELECT * FROM reviews').single;
      expect(row['review_status'], 'failed');
      expect(row['error_message'], 'review engine timed out');

      final record = await sessionDao.findSessionById(session.id);
      expect(record!.review, isNotNull);
      expect(record.review!.status, ReviewStatus.failed);
      expect(record.review!.errorMessage, 'review engine timed out');
    });

    test('duplicate Review insert keeps the first row', () async {
      final session = _buildSession();
      final review = Review.completed(
        id: 'review-1',
        sessionId: session.id,
        requirementScore: 90,
        riskLevel: RiskLevel.low,
        summary: 'Initial review.',
        reviewer: 'rule-checks',
        createdAt: DateTime.utc(2026, 5, 4, 7, 3),
      );
      final duplicateReview = Review.failed(
        id: 'review-1',
        sessionId: session.id,
        errorMessage: 'duplicate replay',
        reviewer: 'rule-checks',
        createdAt: DateTime.utc(2026, 5, 4, 7, 4),
      );

      await sessionDao.insertSession(session);
      await reviewDao.insertReview(review);
      await reviewDao.insertReview(duplicateReview);

      final record = await sessionDao.findSessionById(session.id);

      expect(record!.review, isNotNull);
      expect(record.review!.status, ReviewStatus.completed);
      expect(record.review!.summary, 'Initial review.');
      expect(record.review!.errorMessage, isNull);
    });

    test(
      'queries recent sessions with optional result and review data',
      () async {
        final olderSession = _buildSession(
          id: 'session-old',
          startedAt: DateTime.utc(2026, 5, 4, 7),
        );
        final newerSession = _buildSession(
          id: 'session-new',
          startedAt: DateTime.utc(2026, 5, 4, 8),
          baselineDirty: true,
        );
        final result = _buildResult(
          id: 'result-new',
          sessionId: newerSession.id,
          baselineDirty: true,
        );
        final review = Review.completed(
          id: 'review-new',
          sessionId: newerSession.id,
          requirementScore: 88,
          riskLevel: RiskLevel.medium,
          summary: 'Storage layer is covered by DAO tests.',
          findings: const [
            ReviewFinding(
              title: 'Add integration coverage',
              severity: RiskLevel.low,
              filePath: 'packages/storage/test/session_dao_test.dart',
              description: 'DAO behavior now has coverage.',
              recommendation: 'Keep file-backed coverage in schema tests.',
            ),
          ],
          missingTests: const ['Hook CLI integration'],
          promptSuggestions: const ['Mention SQLite persistence explicitly.'],
          reviewer: 'rule-checks',
          createdAt: DateTime.utc(2026, 5, 4, 8, 3),
        );

        await sessionDao.insertSession(olderSession);
        await sessionDao.insertSession(newerSession);
        await resultDao.insertResult(result);
        await reviewDao.insertReview(review);

        final records = await sessionDao.listRecentSessions();

        expect(records.map((record) => record.session.id), [
          'session-new',
          'session-old',
        ]);
        expect(records.first.result!.reliability, Reliability.low);
        expect(records.first.review!.requirementScore, 88);
        expect(
          records.first.review!.findings.single.title,
          'Add integration coverage',
        );
        expect(records.last.result, isNull);
        expect(records.last.review, isNull);
      },
    );
  });
}

Session _buildSession({
  String id = 'session-1',
  DateTime? startedAt,
  DateTime? endedAt,
  int? latencyMs,
  SessionStatus status = SessionStatus.running,
  bool baselineDirty = false,
}) {
  final sessionStartedAt = startedAt ?? DateTime.utc(2026, 5, 4, 7);

  return Session(
    id: id,
    provider: 'claude-code',
    model: 'claude-sonnet',
    prompt: 'Create storage schema',
    repoPath: '/workspace/prompt_trace',
    branch: 'main',
    startedAt: sessionStartedAt,
    endedAt: endedAt,
    latencyMs: latencyMs,
    status: status,
    baselineCommit: 'abc123',
    baselineStatus: baselineDirty ? ' M packages/storage/lib/storage.dart' : '',
    baselineDirty: baselineDirty,
    metadata: const {'hook': 'session-start'},
  );
}

SessionResult _buildResult({
  String id = 'result-1',
  required String sessionId,
  bool baselineDirty = false,
}) {
  return SessionResult.fromBaseline(
    id: id,
    sessionId: sessionId,
    finalStatus: ' M packages/storage/lib/storage.dart',
    gitDiff: 'diff --git a/packages/storage/lib/storage.dart',
    responseText: 'Implemented the storage schema and DAO mapping.',
    tokenUsage: const TokenUsage(inputTokens: 256, outputTokens: 128),
    changedFiles: const ['packages/storage/lib/storage.dart'],
    untrackedFiles: const ['packages/storage/test/session_dao_test.dart'],
    fileStats: const FileStats(added: 1, modified: 1, deleted: 0),
    capturedCommands: const [
      CapturedCommand(
        command: 'dart test',
        exitCode: 0,
        stdout: 'All tests passed!',
      ),
    ],
    baselineDirty: baselineDirty,
    createdAt: DateTime.utc(2026, 5, 4, 7, 2),
  );
}
