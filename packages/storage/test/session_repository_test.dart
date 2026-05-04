import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_storage/storage.dart';
import 'package:test/test.dart';

void main() {
  group('SqliteSessionRepository', () {
    late PromptTraceDatabase database;
    late SqliteSessionRepository repository;

    setUp(() {
      database = PromptTraceDatabase.openInMemory();
      repository = SqliteSessionRepository(database);
    });

    tearDown(() {
      database.close();
    });

    test('implements the core SessionRepository contract', () {
      expect(repository, isA<SessionRepository>());
    });

    test(
      'persists sessions, results, and reviews through one boundary',
      () async {
        final session = _buildSession();
        final completedSession = _buildSession(
          status: SessionStatus.completed,
          endedAt: DateTime.utc(2026, 5, 4, 9, 1),
          latencyMs: 60000,
        );
        final result = _buildResult(sessionId: session.id);
        final review = Review.completed(
          id: 'review-5',
          sessionId: session.id,
          requirementScore: 86,
          riskLevel: RiskLevel.low,
          summary: 'Repository mapping is persisted.',
          createdAt: DateTime.utc(2026, 5, 4, 9, 2),
          reviewer: 'rule-checks',
        );

        await repository.saveSession(session);
        await repository.updateSession(completedSession);
        await repository.saveResult(result);
        await repository.saveReview(review);

        final record = await repository.findSessionById(session.id);

        expect(record, isNotNull);
        expect(record!.session.status, SessionStatus.completed);
        expect(record.session.latencyMs, 60000);
        expect(record.result!.id, 'result-5');
        expect(record.result!.changedFiles, ['packages/core/lib/core.dart']);
        expect(record.review!.id, 'review-5');
        expect(record.review!.requirementScore, 86);
      },
    );
  });
}

Session _buildSession({
  SessionStatus status = SessionStatus.running,
  DateTime? endedAt,
  int? latencyMs,
}) {
  return Session(
    id: 'claude-session-5',
    provider: 'claude-code',
    model: 'claude-sonnet-4',
    prompt: 'Add local collector use cases.',
    repoPath: '/workspace/prompt_trace',
    branch: 'task-5-local-collector',
    startedAt: DateTime.utc(2026, 5, 4, 9),
    endedAt: endedAt,
    latencyMs: latencyMs,
    status: status,
    baselineCommit: 'abc123',
    baselineStatus: '',
    baselineDirty: false,
    metadata: const {'hook': 'session-start'},
  );
}

SessionResult _buildResult({required String sessionId}) {
  return SessionResult.fromBaseline(
    id: 'result-5',
    sessionId: sessionId,
    finalStatus: ' M packages/core/lib/core.dart',
    gitDiff:
        'diff --git a/packages/core/lib/core.dart b/packages/core/lib/core.dart',
    changedFiles: const ['packages/core/lib/core.dart'],
    untrackedFiles: const [],
    fileStats: const FileStats(added: 1, modified: 1, deleted: 0),
    capturedCommands: const [],
    baselineDirty: false,
    createdAt: DateTime.utc(2026, 5, 4, 9, 1),
  );
}
