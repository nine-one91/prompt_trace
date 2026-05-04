import 'package:prompt_trace_core/core.dart';
import 'package:test/test.dart';

void main() {
  group('SessionCollector', () {
    const repoPath = '/workspace/prompt_trace';
    final startedAt = DateTime.utc(2026, 5, 4, 9);
    final endedAt = DateTime.utc(2026, 5, 4, 9, 1, 30);

    late _InMemorySessionRepository sessions;
    late _FakeGitRepository git;
    late _FakeReviewRepository reviews;
    late SessionCollector collector;

    SessionStarted startEvent({String sessionId = 'claude-session-5'}) {
      return SessionStarted(
        sessionId: sessionId,
        provider: 'claude-code',
        model: 'claude-sonnet-4',
        prompt: 'Collect this Claude Code session.',
        repoPath: repoPath,
        occurredAt: startedAt,
        rawMetadata: const {'hook': 'session-start'},
      );
    }

    SessionEnded endEvent({
      String sessionId = 'claude-session-5',
      SessionStatus status = SessionStatus.completed,
      String? errorMessage,
      String responseText = 'Implemented the requested collector changes.',
      TokenUsage tokenUsage = const TokenUsage(
        inputTokens: 128,
        outputTokens: 64,
      ),
    }) {
      return SessionEnded(
        sessionId: sessionId,
        provider: 'claude-code',
        status: status,
        errorMessage: errorMessage,
        responseText: responseText,
        tokenUsage: tokenUsage,
        occurredAt: endedAt,
        rawMetadata: const {'hook': 'session-end'},
      );
    }

    setUp(() {
      sessions = _InMemorySessionRepository();
      git = _FakeGitRepository();
      reviews = _FakeReviewRepository();
      collector = SessionCollector(
        sessionRepository: sessions,
        gitRepository: git,
        reviewRepository: reviews,
      );
    });

    test(
      'start event creates a running Session with baseline Git data',
      () async {
        git
          ..branch = 'task-5-local-collector'
          ..headCommitValue = 'abc123'
          ..baselineStatus = ' M packages/core/lib/core.dart';

        await collector.collect(startEvent());

        final record = await sessions.findSessionById('claude-session-5');
        final session = record!.session;

        expect(session.id, 'claude-session-5');
        expect(session.provider, 'claude-code');
        expect(session.model, 'claude-sonnet-4');
        expect(session.prompt, 'Collect this Claude Code session.');
        expect(session.repoPath, repoPath);
        expect(session.branch, 'task-5-local-collector');
        expect(session.startedAt, startedAt);
        expect(session.status, SessionStatus.running);
        expect(session.baselineCommit, 'abc123');
        expect(session.baselineStatus, ' M packages/core/lib/core.dart');
        expect(session.baselineDirty, isTrue);
        expect(session.metadata, containsPair('hook', 'session-start'));
        expect(record.result, isNull);
        expect(record.review, isNull);
      },
    );

    test('duplicate start event keeps the first recorded baseline', () async {
      git
        ..branch = 'main'
        ..headCommitValue = 'abc123'
        ..baselineStatus = '';

      await collector.collect(startEvent());

      git
        ..branch = 'duplicate-start'
        ..headCommitValue = 'def456'
        ..finalStatus = ' M packages/core/lib/duplicate.dart';

      await collector.collect(startEvent());

      final record = await sessions.findSessionById('claude-session-5');
      final session = record!.session;

      expect(session.branch, 'main');
      expect(session.baselineCommit, 'abc123');
      expect(session.baselineStatus, '');
      expect(session.baselineDirty, isFalse);
      expect(session.status, SessionStatus.running);
      expect(record.result, isNull);
    });

    test('end event updates Session and writes Result', () async {
      await collector.collect(startEvent());

      await collector.collect(endEvent());

      final record = await sessions.findSessionById('claude-session-5');

      expect(record!.session.status, SessionStatus.completed);
      expect(record.session.endedAt, endedAt);
      expect(record.session.latencyMs, 90000);
      expect(record.result, isNotNull);
      expect(record.result!.id, 'claude-session-5-result');
      expect(record.result!.finalStatus, ' M packages/core/lib/core.dart');
      expect(record.result!.gitDiff, contains('diff --git'));
      expect(record.result!.changedFiles, ['packages/core/lib/core.dart']);
      expect(record.result!.untrackedFiles, [
        'packages/core/test/session_collector_test.dart',
      ]);
      expect(record.result!.fileStats.modified, 1);
      expect(record.result!.createdAt, endedAt);
      expect(
        record.result!.responseText,
        'Implemented the requested collector changes.',
      );
      expect(record.result!.tokenUsage.inputTokens, 128);
      expect(record.result!.tokenUsage.outputTokens, 64);
      expect(record.review, isNotNull);
      expect(record.review!.status, ReviewStatus.completed);
    });

    test('duplicate end event keeps the first recorded result', () async {
      await collector.collect(startEvent());
      await collector.collect(endEvent());

      git
        ..finalStatus = ' M packages/core/lib/duplicate_end.dart'
        ..finalDiff =
            'diff --git a/packages/core/lib/duplicate_end.dart b/packages/core/lib/duplicate_end.dart'
        ..finalChangedFiles = const ['packages/core/lib/duplicate_end.dart'];

      await collector.collect(endEvent());

      final record = await sessions.findSessionById('claude-session-5');

      expect(record!.session.status, SessionStatus.completed);
      expect(record.result!.finalStatus, ' M packages/core/lib/core.dart');
      expect(record.result!.changedFiles, ['packages/core/lib/core.dart']);
      expect(record.review!.status, ReviewStatus.completed);
    });

    test(
      'review failure writes failed Review and keeps Session and Result',
      () async {
        reviews.failure = Exception('review unavailable');

        await collector.collect(startEvent());
        await collector.collect(endEvent());

        final record = await sessions.findSessionById('claude-session-5');

        expect(record!.session.status, SessionStatus.completed);
        expect(record.result, isNotNull);
        expect(record.review, isNotNull);
        expect(record.review!.id, 'claude-session-5-review');
        expect(record.review!.status, ReviewStatus.failed);
        expect(record.review!.errorMessage, 'review unavailable');
      },
    );

    test(
      'Git final collection failure keeps Session and does not create Result',
      () async {
        git.finalDiffFailure = Exception('diff unavailable');

        await collector.collect(startEvent());
        await collector.collect(endEvent());

        final record = await sessions.findSessionById('claude-session-5');

        expect(record!.session.status, SessionStatus.failed);
        expect(
          record.session.errorMessage,
          'Git collection failed: diff unavailable',
        );
        expect(record.result, isNull);
        expect(record.review, isNull);
      },
    );

    test('dirty baseline creates low reliability Result', () async {
      git.baselineStatus = ' M packages/core/lib/core.dart';

      await collector.collect(startEvent());
      await collector.collect(endEvent());

      final record = await sessions.findSessionById('claude-session-5');

      expect(record!.session.baselineDirty, isTrue);
      expect(record.result!.reliability, Reliability.low);
    });

    test('clean baseline creates high reliability Result', () async {
      git.baselineStatus = '';

      await collector.collect(startEvent());
      await collector.collect(endEvent());

      final record = await sessions.findSessionById('claude-session-5');

      expect(record!.session.baselineDirty, isFalse);
      expect(record.result!.reliability, Reliability.high);
    });
  });
}

final class _InMemorySessionRepository implements SessionRepository {
  final _sessions = <String, Session>{};
  final _results = <String, SessionResult>{};
  final _reviews = <String, Review>{};

  @override
  Future<void> saveSession(Session session) async {
    _sessions[session.id] = session;
  }

  @override
  Future<void> updateSession(Session session) async {
    _sessions[session.id] = session;
  }

  @override
  Future<void> saveResult(SessionResult result) async {
    _results[result.sessionId] = result;
  }

  @override
  Future<void> saveReview(Review review) async {
    _reviews[review.sessionId] = review;
  }

  @override
  Future<SessionRecord?> findSessionById(String id) async {
    final session = _sessions[id];

    if (session == null) {
      return null;
    }

    return SessionRecord(
      session: session,
      result: _results[id],
      review: _reviews[id],
    );
  }

  @override
  Future<List<SessionRecord>> listSessions({int limit = 100}) async {
    final records = <SessionRecord>[];
    for (final session in _sessions.values.take(limit)) {
      records.add(
        SessionRecord(
          session: session,
          result: _results[session.id],
          review: _reviews[session.id],
        ),
      );
    }

    return records;
  }
}

final class _FakeGitRepository implements GitRepository {
  String branch = 'main';
  String headCommitValue = 'abc123';
  String baselineStatus = '';
  String finalStatus = ' M packages/core/lib/core.dart';
  String finalDiff =
      'diff --git a/packages/core/lib/core.dart b/packages/core/lib/core.dart';
  List<String> finalChangedFiles = const ['packages/core/lib/core.dart'];
  List<String> finalUntrackedFiles = const [
    'packages/core/test/session_collector_test.dart',
  ];
  FileStats finalFileStats = const FileStats(added: 1, modified: 1, deleted: 0);
  Object? finalDiffFailure;

  var _statusCalls = 0;

  @override
  Future<String> currentBranch({required String repoPath}) async => branch;

  @override
  Future<String> headCommit({required String repoPath}) async {
    return headCommitValue;
  }

  @override
  Future<String> statusShort({required String repoPath}) async {
    _statusCalls += 1;

    if (_statusCalls == 1) {
      return baselineStatus;
    }

    return finalStatus;
  }

  @override
  Future<String> changedDiff({required String repoPath}) async {
    final failure = finalDiffFailure;
    if (failure != null) {
      throw failure;
    }

    return finalDiff;
  }

  @override
  Future<List<String>> changedFiles({required String repoPath}) async {
    return finalChangedFiles;
  }

  @override
  Future<List<String>> untrackedFiles({required String repoPath}) async {
    return finalUntrackedFiles;
  }

  @override
  Future<FileStats> fileStats({required String repoPath}) async {
    return finalFileStats;
  }
}

final class _FakeReviewRepository implements ReviewRepository {
  Object? failure;

  @override
  Future<Review> createReview({
    required Session session,
    required SessionResult result,
  }) async {
    final error = failure;
    if (error != null) {
      throw error;
    }

    return Review.completed(
      id: '${session.id}-review',
      sessionId: session.id,
      requirementScore: 90,
      riskLevel: RiskLevel.low,
      summary: 'The collected diff matches the prompt.',
      createdAt: result.createdAt,
      reviewer: 'fake-reviewer',
    );
  }
}
