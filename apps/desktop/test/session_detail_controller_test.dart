import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_desktop/features/sessions/session_detail_controller.dart';
import 'package:prompt_trace_storage/storage.dart';

void main() {
  group('SessionDetailController', () {
    late PromptTraceDatabase database;
    late SqliteSessionRepository repository;
    late SessionDetailController controller;

    setUp(() {
      database = PromptTraceDatabase.openInMemory();
      repository = SqliteSessionRepository(database);
      controller = SessionDetailController(repository: repository);
    });

    tearDown(() {
      controller.dispose();
      database.close();
    });

    test(
      'selecting a session loads prompt, result, metadata, review, and suggestions',
      () async {
        final session = _session();
        await repository.saveSession(session);
        await repository.saveResult(_result(sessionId: session.id));
        await repository.saveReview(_completedReview(sessionId: session.id));

        await controller.load(session.id);

        expect(controller.isLoading, isFalse);
        expect(
          controller.record!.session.prompt,
          'Add desktop data controllers.',
        );
        expect(controller.prompt, 'Add desktop data controllers.');
        expect(controller.result!.changedFiles, [
          'apps/desktop/lib/features/sessions/session_list_controller.dart',
        ]);
        expect(controller.metadata, containsPair('hook', 'session-start'));
        expect(controller.review!.summary, 'Controller reads SQLite records.');
        expect(controller.promptSuggestions, [
          'Mention the DB path used for tests.',
        ]);
      },
    );

    test('review failed state still exposes prompt and diff', () async {
      final session = _session(id: 'review-failed');
      await repository.saveSession(session);
      await repository.saveResult(_result(sessionId: session.id));
      await repository.saveReview(
        Review.failed(
          id: 'review-failed-review',
          sessionId: session.id,
          errorMessage: 'review timed out',
          createdAt: DateTime.utc(2026, 5, 4, 10, 4),
        ),
      );

      await controller.load(session.id);

      expect(controller.review!.status, ReviewStatus.failed);
      expect(controller.reviewErrorMessage, 'review timed out');
      expect(controller.prompt, 'Add desktop data controllers.');
      expect(controller.gitDiff, contains('diff --git'));
    });

    test('low reliability state is preserved for UI', () async {
      final session = _session(id: 'dirty', baselineDirty: true);
      await repository.saveSession(session);
      await repository.saveResult(
        _result(sessionId: session.id, baselineDirty: true),
      );

      await controller.load(session.id);

      expect(controller.reliability, Reliability.low);
      expect(controller.isLowReliability, isTrue);
    });
  });
}

Session _session({String id = 'session-1', bool baselineDirty = false}) {
  return Session(
    id: id,
    provider: 'claude-code',
    model: 'unknown',
    prompt: 'Add desktop data controllers.',
    repoPath: '/workspace/prompt_trace',
    branch: 'task-8-desktop-sqlite-read-flow',
    startedAt: DateTime.utc(2026, 5, 4, 10),
    endedAt: DateTime.utc(2026, 5, 4, 10, 2),
    latencyMs: 120000,
    status: SessionStatus.completed,
    baselineCommit: 'abc123',
    baselineStatus: baselineDirty ? ' M apps/desktop/lib/app.dart' : '',
    baselineDirty: baselineDirty,
    metadata: const {'hook': 'session-start'},
  );
}

SessionResult _result({required String sessionId, bool baselineDirty = false}) {
  return SessionResult.fromBaseline(
    id: '$sessionId-result',
    sessionId: sessionId,
    finalStatus:
        ' M apps/desktop/lib/features/sessions/session_list_controller.dart',
    gitDiff:
        'diff --git a/apps/desktop/lib/features/sessions/session_list_controller.dart b/apps/desktop/lib/features/sessions/session_list_controller.dart',
    changedFiles: const [
      'apps/desktop/lib/features/sessions/session_list_controller.dart',
    ],
    untrackedFiles: const [],
    fileStats: const FileStats(added: 1, modified: 1, deleted: 0),
    capturedCommands: const [],
    baselineDirty: baselineDirty,
    createdAt: DateTime.utc(2026, 5, 4, 10, 3),
  );
}

Review _completedReview({required String sessionId}) {
  return Review.completed(
    id: '$sessionId-review',
    sessionId: sessionId,
    requirementScore: 92,
    riskLevel: RiskLevel.low,
    summary: 'Controller reads SQLite records.',
    promptSuggestions: const ['Mention the DB path used for tests.'],
    createdAt: DateTime.utc(2026, 5, 4, 10, 4),
    reviewer: 'rule-based',
  );
}
