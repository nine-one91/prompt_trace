import 'package:prompt_trace_core/core.dart';

final class RuleCheckResult {
  const RuleCheckResult({required this.findings, required this.missingTests});

  final List<ReviewFinding> findings;
  final List<String> missingTests;
}

final class DiffRuleChecks {
  const DiffRuleChecks({this.largeDiffLineThreshold = 400});

  final int largeDiffLineThreshold;

  RuleCheckResult evaluate({
    required List<String> changedFiles,
    required String gitDiff,
    required bool baselineDirty,
  }) {
    final findings = <ReviewFinding>[];
    final missingTests = <String>[];
    final lowerFiles = changedFiles.map((file) => file.toLowerCase()).toList();
    final lowerDiff = gitDiff.toLowerCase();

    if (_hasChangedProductionFile(changedFiles) &&
        !_hasChangedTestFile(changedFiles)) {
      missingTests.add('Add or update tests for changed production files.');
    }

    if (_anyContains(lowerFiles, const [
      'auth',
      'login',
      'oauth',
      'password',
      'token',
    ])) {
      findings.add(
        _finding(
          title: 'Authentication flow changed',
          severity: RiskLevel.high,
          filePath: _firstMatchingFile(changedFiles, const [
            'auth',
            'login',
            'oauth',
            'password',
            'token',
          ]),
          description:
              'Authentication and session behavior can create access regressions.',
          recommendation:
              'Verify success, failure, and permission-denied paths.',
        ),
      );
    }

    if (_anyContains(lowerFiles, const ['payment', 'checkout', 'billing'])) {
      findings.add(
        _finding(
          title: 'Payment flow changed',
          severity: RiskLevel.high,
          filePath: _firstMatchingFile(changedFiles, const [
            'payment',
            'checkout',
            'billing',
          ]),
          description: 'Payment changes can affect billing correctness.',
          recommendation:
              'Verify amount, retry, failure, and rollback behavior.',
        ),
      );
    }

    if (_anyContains(lowerFiles, const ['delete', 'remove', 'destroy']) ||
        lowerDiff.contains('delete') ||
        lowerDiff.contains('remove') ||
        lowerDiff.contains('drop table')) {
      findings.add(
        _finding(
          title: 'Deletion behavior changed',
          severity: RiskLevel.high,
          filePath: _firstMatchingFile(changedFiles, const [
            'delete',
            'remove',
            'destroy',
          ]),
          description: 'Deletion changes can cause irreversible data loss.',
          recommendation:
              'Verify guardrails, authorization, and recovery behavior.',
        ),
      );
    }

    if (_anyContains(lowerFiles, const ['migration', 'migrations'])) {
      findings.add(
        _finding(
          title: 'Database migration changed',
          severity: RiskLevel.high,
          filePath: _firstMatchingFile(changedFiles, const [
            'migration',
            'migrations',
          ]),
          description: 'Migration changes can affect existing local data.',
          recommendation:
              'Verify migration, rollback, and fresh database paths.',
        ),
      );
    }

    if (_anyContains(lowerFiles, const ['.env', 'environment', 'config'])) {
      findings.add(
        _finding(
          title: 'Environment configuration changed',
          severity: RiskLevel.medium,
          filePath: _firstMatchingFile(changedFiles, const [
            '.env',
            'environment',
            'config',
          ]),
          description:
              'Environment changes can break local or release configuration.',
          recommendation:
              'Verify documented defaults and missing-variable behavior.',
        ),
      );
    }

    if (_lineCount(gitDiff) > largeDiffLineThreshold) {
      findings.add(
        _finding(
          title: 'Large diff',
          severity: RiskLevel.medium,
          filePath: changedFiles.isEmpty ? 'git diff' : changedFiles.first,
          description:
              'Large diffs are harder to review and can hide unrelated changes.',
          recommendation:
              'Split unrelated changes and verify the affected workflows.',
        ),
      );
    }

    if (lowerFiles.any(_isDependencyManifest)) {
      findings.add(
        _finding(
          title: 'Dependency manifest changed',
          severity: RiskLevel.medium,
          filePath: changedFiles.firstWhere(
            (file) => _isDependencyManifest(file.toLowerCase()),
          ),
          description:
              'Dependency updates can alter runtime or build behavior.',
          recommendation:
              'Run dependency resolution, tests, and any affected build checks.',
        ),
      );
    }

    if (baselineDirty) {
      findings.add(
        _finding(
          title: 'Low reliability baseline',
          severity: RiskLevel.medium,
          filePath: 'worktree',
          description:
              'The session started from a dirty worktree, so the diff may include pre-existing changes.',
          recommendation:
              'Treat attribution as low reliability and inspect baseline status.',
        ),
      );
    }

    return RuleCheckResult(
      findings: List.unmodifiable(findings),
      missingTests: List.unmodifiable(missingTests),
    );
  }
}

ReviewFinding _finding({
  required String title,
  required RiskLevel severity,
  required String filePath,
  required String description,
  required String recommendation,
}) {
  return ReviewFinding(
    title: title,
    severity: severity,
    filePath: filePath,
    description: description,
    recommendation: recommendation,
  );
}

bool _hasChangedProductionFile(List<String> changedFiles) {
  return changedFiles.any((file) {
    final lower = file.toLowerCase();

    return !_isTestFile(lower) && _isSourceFile(lower);
  });
}

bool _hasChangedTestFile(List<String> changedFiles) {
  return changedFiles.any((file) => _isTestFile(file.toLowerCase()));
}

bool _isSourceFile(String file) {
  return file.endsWith('.dart') ||
      file.endsWith('.js') ||
      file.endsWith('.ts') ||
      file.endsWith('.py') ||
      file.endsWith('.sql');
}

bool _isTestFile(String file) {
  return file.startsWith('test/') ||
      file.contains('/test/') ||
      file.endsWith('_test.dart') ||
      file.endsWith('.test.ts') ||
      file.endsWith('.test.js') ||
      file.endsWith('_test.py');
}

bool _anyContains(List<String> values, List<String> needles) {
  return values.any((value) => needles.any((needle) => value.contains(needle)));
}

String _firstMatchingFile(List<String> files, List<String> needles) {
  return files.firstWhere(
    (file) => needles.any((needle) => file.toLowerCase().contains(needle)),
    orElse: () => files.isEmpty ? 'git diff' : files.first,
  );
}

int _lineCount(String value) {
  if (value.isEmpty) {
    return 0;
  }

  return value.split('\n').length;
}

bool _isDependencyManifest(String file) {
  return file == 'pubspec.yaml' ||
      file == 'pubspec.lock' ||
      file == 'package.json' ||
      file == 'package-lock.json' ||
      file == 'yarn.lock' ||
      file == 'pnpm-lock.yaml' ||
      file == 'cargo.toml' ||
      file == 'cargo.lock' ||
      file == 'requirements.txt' ||
      file == 'pyproject.toml' ||
      file == 'gemfile' ||
      file == 'gemfile.lock' ||
      file == 'go.mod' ||
      file == 'go.sum';
}
