import 'dart:io';

import 'package:prompt_trace_core/core.dart';
import 'package:test/test.dart';

void main() {
  final startedAt = DateTime.utc(2026, 5, 4, 7);
  final endedAt = DateTime.utc(2026, 5, 4, 7, 2);
  final createdAt = DateTime.utc(2026, 5, 4, 7, 3);

  Session buildSession({bool baselineDirty = false}) {
    return Session(
      id: 'claude-session-123',
      provider: 'claude-code',
      model: 'claude-sonnet',
      prompt: 'Define core domain contracts',
      repoPath: '/workspace/prompt_trace',
      branch: 'main',
      startedAt: startedAt,
      status: SessionStatus.running,
      baselineCommit: 'abc123',
      baselineStatus: baselineDirty ? ' M lib/core.dart' : '',
      baselineDirty: baselineDirty,
    );
  }

  SessionResult buildResult({required bool baselineDirty}) {
    return SessionResult.fromBaseline(
      id: 'result-1',
      sessionId: 'claude-session-123',
      finalStatus: ' M lib/core.dart',
      gitDiff: 'diff --git a/lib/core.dart b/lib/core.dart',
      changedFiles: const ['lib/core.dart'],
      untrackedFiles: const [],
      fileStats: const FileStats(added: 1, modified: 1, deleted: 0),
      capturedCommands: const [
        CapturedCommand(command: 'dart test', exitCode: 0),
      ],
      baselineDirty: baselineDirty,
      createdAt: createdAt,
    );
  }

  test(
    'Session stores prompt, provider, repository, and baseline metadata',
    () {
      final session = buildSession(baselineDirty: true);

      expect(session.id, 'claude-session-123');
      expect(session.provider, 'claude-code');
      expect(session.model, 'claude-sonnet');
      expect(session.prompt, 'Define core domain contracts');
      expect(session.repoPath, '/workspace/prompt_trace');
      expect(session.branch, 'main');
      expect(session.baselineCommit, 'abc123');
      expect(session.baselineStatus, ' M lib/core.dart');
      expect(session.baselineDirty, isTrue);
    },
  );

  test('SessionResult derives reliability from the baseline dirty state', () {
    final cleanResult = buildResult(baselineDirty: false);
    final dirtyResult = buildResult(baselineDirty: true);

    expect(cleanResult.reliability, Reliability.high);
    expect(dirtyResult.reliability, Reliability.low);
  });

  test('Review represents pending, completed, and failed states', () {
    final pending = Review.pending(
      id: 'review-pending',
      sessionId: 'claude-session-123',
      createdAt: createdAt,
    );
    final completed = Review.completed(
      id: 'review-completed',
      sessionId: 'claude-session-123',
      requirementScore: 92,
      riskLevel: RiskLevel.low,
      summary: 'The diff satisfies the requested core contract.',
      findings: const [],
      missingTests: const [],
      promptSuggestions: const ['Name required files and verification.'],
      reviewer: 'rule-checks',
      createdAt: createdAt,
    );
    final failed = Review.failed(
      id: 'review-failed',
      sessionId: 'claude-session-123',
      errorMessage: 'review engine timed out',
      reviewer: 'rule-checks',
      createdAt: createdAt,
    );

    expect(pending.status, ReviewStatus.pending);
    expect(completed.status, ReviewStatus.completed);
    expect(completed.requirementScore, 92);
    expect(completed.riskLevel, RiskLevel.low);
    expect(failed.status, ReviewStatus.failed);
    expect(failed.errorMessage, 'review engine timed out');
  });

  test(
    'ReviewFinding stores severity and file-level recommendation details',
    () {
      const finding = ReviewFinding(
        title: 'Missing persistence test',
        severity: RiskLevel.medium,
        filePath: 'packages/storage/lib/storage.dart',
        lineNumber: 42,
        description: 'Result writes are not covered by an integration test.',
        recommendation: 'Add a SQLite-backed DAO test for result insertion.',
      );

      expect(finding.title, 'Missing persistence test');
      expect(finding.severity, RiskLevel.medium);
      expect(finding.filePath, 'packages/storage/lib/storage.dart');
      expect(finding.lineNumber, 42);
      expect(
        finding.description,
        'Result writes are not covered by an integration test.',
      );
      expect(
        finding.recommendation,
        'Add a SQLite-backed DAO test for result insertion.',
      );
    },
  );

  test(
    'Provider events distinguish start and end with the same session id',
    () {
      final started = SessionStarted(
        sessionId: 'claude-session-123',
        provider: 'claude-code',
        model: 'claude-sonnet',
        prompt: 'Define core domain contracts',
        repoPath: '/workspace/prompt_trace',
        occurredAt: startedAt,
        rawMetadata: const {'hook': 'session-start'},
      );
      final ended = SessionEnded(
        sessionId: 'claude-session-123',
        provider: 'claude-code',
        status: SessionStatus.completed,
        occurredAt: endedAt,
        errorMessage: null,
        rawMetadata: const {'hook': 'session-end'},
      );

      expect(started, isA<SessionStarted>());
      expect(ended, isA<SessionEnded>());
      expect(started.sessionId, ended.sessionId);
      expect(started.prompt, 'Define core domain contracts');
      expect(ended.status, SessionStatus.completed);
    },
  );

  test('SessionRecord combines a session with optional result and review', () {
    final session = buildSession();
    final result = buildResult(baselineDirty: false);
    final review = Review.pending(
      id: 'review-1',
      sessionId: session.id,
      createdAt: createdAt,
    );

    final record = SessionRecord(
      session: session,
      result: result,
      review: review,
    );
    final sessionOnlyRecord = SessionRecord(session: session);

    expect(record.session, same(session));
    expect(record.result, same(result));
    expect(record.review, same(review));
    expect(sessionOnlyRecord.result, isNull);
    expect(sessionOnlyRecord.review, isNull);
  });

  test('repository interfaces expose boundaries without platform imports', () {
    expect(_SessionRepositoryFake(), isA<SessionRepository>());
    expect(_GitRepositoryFake(), isA<GitRepository>());
    expect(_ReviewRepositoryFake(), isA<ReviewRepository>());

    for (final path in [
      'lib/repositories/session_repository.dart',
      'lib/repositories/git_repository.dart',
      'lib/repositories/review_repository.dart',
    ]) {
      final source = File(path).readAsStringSync();

      expect(source, isNot(contains('dart:io')), reason: path);
      expect(source, isNot(contains('Process')), reason: path);
      expect(source, isNot(contains('package:flutter')), reason: path);
      expect(source, isNot(contains('package:sqlite')), reason: path);
      expect(source, isNot(contains('sqlite3')), reason: path);
    }
  });
}

final class _SessionRepositoryFake implements SessionRepository {
  @override
  Future<SessionRecord?> findSessionById(String id) async => null;

  @override
  Future<List<SessionRecord>> listSessions({int limit = 100}) async => const [];

  @override
  Future<void> saveResult(SessionResult result) async {}

  @override
  Future<void> saveReview(Review review) async {}

  @override
  Future<void> saveSession(Session session) async {}

  @override
  Future<void> updateSession(Session session) async {}
}

final class _GitRepositoryFake implements GitRepository {
  @override
  Future<String> changedDiff({required String repoPath}) async => '';

  @override
  Future<List<String>> changedFiles({required String repoPath}) async =>
      const [];

  @override
  Future<String> currentBranch({required String repoPath}) async => 'main';

  @override
  Future<FileStats> fileStats({required String repoPath}) async {
    return const FileStats(added: 0, modified: 0, deleted: 0);
  }

  @override
  Future<String> headCommit({required String repoPath}) async => 'abc123';

  @override
  Future<String> statusShort({required String repoPath}) async => '';

  @override
  Future<List<String>> untrackedFiles({required String repoPath}) async =>
      const [];
}

final class _ReviewRepositoryFake implements ReviewRepository {
  @override
  Future<Review> createReview({
    required Session session,
    required SessionResult result,
  }) async {
    return Review.pending(
      id: 'review-1',
      sessionId: session.id,
      createdAt: DateTime.utc(2026, 5, 4),
    );
  }
}
