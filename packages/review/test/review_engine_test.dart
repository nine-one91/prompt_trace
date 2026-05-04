import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_review/review.dart';
import 'package:test/test.dart';

void main() {
  group('ReviewEngine', () {
    const engine = ReviewEngine();

    test(
      'composes diff checks and prompt suggestions into a completed Review',
      () {
        final review = engine.review(session: _session(), result: _result());

        expect(review.id, 'session-6-review');
        expect(review.sessionId, 'session-6');
        expect(review.status, ReviewStatus.completed);
        expect(review.reviewer, 'rule-based');
        expect(review.requirementScore, lessThan(100));
        expect(review.riskLevel, RiskLevel.medium);
        expect(review.summary, contains('2 changed files'));
        expect(review.findings.map((finding) => finding.title), [
          'Low reliability baseline',
        ]);
        expect(review.missingTests, [
          'Add or update tests for changed production files.',
        ]);
        expect(
          review.promptSuggestions,
          contains(
            'Add explicit verification steps such as tests or commands.',
          ),
        );
      },
    );

    test('raises high risk for sensitive high-impact changes', () {
      final review = engine.review(
        session: _session(prompt: 'Update checkout flow and run tests.'),
        result: _result(
          changedFiles: const [
            'lib/payment/checkout.dart',
            'test/checkout_test.dart',
          ],
          gitDiff: '''
diff --git a/lib/payment/checkout.dart b/lib/payment/checkout.dart
+chargeCustomer();
''',
          baselineDirty: false,
        ),
      );

      expect(review.riskLevel, RiskLevel.high);
      expect(
        review.findings.map((finding) => finding.title),
        contains('Payment flow changed'),
      );
    });

    test('adds a finding for failed captured commands', () {
      final review = engine.review(
        session: _session(
          prompt:
              'Update packages/review/lib/src/review_engine.dart and run tests.',
          baselineDirty: false,
        ),
        result: _result(
          changedFiles: const [
            'packages/review/lib/src/review_engine.dart',
            'packages/review/test/review_engine_test.dart',
          ],
          baselineDirty: false,
          capturedCommands: const [
            CapturedCommand(
              command: 'dart test',
              exitCode: 1,
              stderr: 'Some tests failed.',
            ),
          ],
        ),
      );

      expect(
        review.findings.map((finding) => finding.title),
        contains('Captured command failed'),
      );
      expect(review.riskLevel, RiskLevel.medium);
    });

    test('can produce Korean review text and suggestions', () {
      final review = const ReviewEngine(
        language: ReviewLanguage.korean,
      ).review(session: _session(), result: _result());

      expect(review.summary, contains('변경 파일 2개'));
      expect(review.findings.single.title, '낮은 신뢰도의 베이스라인');
      expect(review.missingTests, ['변경된 프로덕션 파일에 대한 테스트를 추가하거나 업데이트하세요.']);
      expect(
        review.promptSuggestions,
        contains('테스트나 명령어 같은 명시적인 검증 단계를 추가하세요.'),
      );
    });
  });

  group('RuleBasedReviewRepository', () {
    test('implements ReviewRepository without external calls', () async {
      const repository = RuleBasedReviewRepository();

      final review = await repository.createReview(
        session: _session(prompt: 'Fix auth bug and run dart test.'),
        result: _result(
          changedFiles: const [
            'lib/auth/session_manager.dart',
            'test/session_manager_test.dart',
          ],
          baselineDirty: false,
        ),
      );

      expect(repository, isA<ReviewRepository>());
      expect(review.status, ReviewStatus.completed);
      expect(review.reviewer, 'rule-based');
      expect(review.riskLevel, RiskLevel.high);
    });
  });
}

Session _session({
  String prompt = 'Fix login issue',
  bool baselineDirty = true,
}) {
  return Session(
    id: 'session-6',
    provider: 'claude-code',
    model: 'claude-sonnet-4',
    prompt: prompt,
    repoPath: '/workspace/prompt_trace',
    branch: 'task-6-diff-review-engine',
    startedAt: DateTime.utc(2026, 5, 4, 10),
    baselineCommit: 'abc123',
    baselineStatus: baselineDirty ? ' M lib/features/login.dart' : '',
    baselineDirty: baselineDirty,
  );
}

SessionResult _result({
  List<String> changedFiles = const [
    'lib/features/session_list.dart',
    'lib/features/session_detail.dart',
  ],
  String gitDiff = '''
diff --git a/lib/features/session_list.dart b/lib/features/session_list.dart
+renderSessionList();
''',
  bool baselineDirty = true,
  List<CapturedCommand> capturedCommands = const [],
}) {
  return SessionResult.fromBaseline(
    id: 'session-6-result',
    sessionId: 'session-6',
    finalStatus: ' M lib/features/session_list.dart',
    gitDiff: gitDiff,
    changedFiles: changedFiles,
    untrackedFiles: const [],
    fileStats: const FileStats(added: 0, modified: 2, deleted: 0),
    capturedCommands: capturedCommands,
    baselineDirty: baselineDirty,
    createdAt: DateTime.utc(2026, 5, 4, 10, 2),
  );
}
