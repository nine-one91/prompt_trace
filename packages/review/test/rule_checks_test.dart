import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_review/review.dart';
import 'package:test/test.dart';

void main() {
  group('DiffRuleChecks', () {
    const checks = DiffRuleChecks();

    test(
      'changed production files without test files produces missingTests',
      () {
        final result = checks.evaluate(
          changedFiles: const ['lib/features/auth/login_controller.dart'],
          gitDiff: _smallDiff,
          baselineDirty: false,
        );

        expect(result.missingTests, [
          'Add or update tests for changed production files.',
        ]);
      },
    );

    test(
      'changed production files with test files do not require more tests',
      () {
        final result = checks.evaluate(
          changedFiles: const [
            'lib/features/auth/login_controller.dart',
            'test/login_controller_test.dart',
          ],
          gitDiff: _smallDiff,
          baselineDirty: false,
        );

        expect(result.missingTests, isEmpty);
      },
    );

    test('sensitive changes raise risk signals', () {
      final result = checks.evaluate(
        changedFiles: const [
          'lib/auth/session_manager.dart',
          'lib/payment/checkout.dart',
          'db/migrations/001_create_orders.sql',
          '.env.example',
          'lib/account/delete_user.dart',
        ],
        gitDiff: '''
diff --git a/lib/account/delete_user.dart b/lib/account/delete_user.dart
+deleteAccount();
''',
        baselineDirty: false,
      );

      expect(_titles(result.findings), contains('Authentication flow changed'));
      expect(_titles(result.findings), contains('Payment flow changed'));
      expect(_titles(result.findings), contains('Deletion behavior changed'));
      expect(_titles(result.findings), contains('Database migration changed'));
      expect(
        _titles(result.findings),
        contains('Environment configuration changed'),
      );
      expect(
        result.findings.where((finding) => finding.severity == RiskLevel.high),
        isNotEmpty,
      );
    });

    test('large diff raises risk signal', () {
      final result = checks.evaluate(
        changedFiles: const ['lib/features/session_list.dart'],
        gitDiff: List<String>.filled(401, '+new line').join('\n'),
        baselineDirty: false,
      );

      expect(_titles(result.findings), contains('Large diff'));
    });

    test('package and dependency changes raise risk signal', () {
      final result = checks.evaluate(
        changedFiles: const ['pubspec.yaml', 'pubspec.lock'],
        gitDiff: _smallDiff,
        baselineDirty: false,
      );

      expect(_titles(result.findings), contains('Dependency manifest changed'));
    });

    test('dirty baseline adds a low-reliability warning finding', () {
      final result = checks.evaluate(
        changedFiles: const ['lib/features/session_list.dart'],
        gitDiff: _smallDiff,
        baselineDirty: true,
      );

      final finding = result.findings.singleWhere(
        (finding) => finding.title == 'Low reliability baseline',
      );

      expect(finding.severity, RiskLevel.medium);
      expect(finding.description, contains('dirty worktree'));
    });
  });
}

const _smallDiff = '''
diff --git a/lib/features/session_list.dart b/lib/features/session_list.dart
+final sessions = <Session>[];
''';

List<String> _titles(List<ReviewFinding> findings) {
  return findings.map((finding) => finding.title).toList();
}
