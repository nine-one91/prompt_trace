import 'package:prompt_trace_core/core.dart';

import 'review_language.dart';

final class RuleCheckResult {
  const RuleCheckResult({required this.findings, required this.missingTests});

  final List<ReviewFinding> findings;
  final List<String> missingTests;
}

final class DiffRuleChecks {
  const DiffRuleChecks({
    this.largeDiffLineThreshold = 400,
    this.language = ReviewLanguage.english,
  });

  final int largeDiffLineThreshold;
  final ReviewLanguage language;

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
      missingTests.add(
        _localized(
          language,
          english: 'Add or update tests for changed production files.',
          korean: '변경된 프로덕션 파일에 대한 테스트를 추가하거나 업데이트하세요.',
        ),
      );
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
          title: _localized(
            language,
            english: 'Authentication flow changed',
            korean: '인증 흐름 변경',
          ),
          severity: RiskLevel.high,
          filePath: _firstMatchingFile(changedFiles, const [
            'auth',
            'login',
            'oauth',
            'password',
            'token',
          ]),
          description: _localized(
            language,
            english:
                'Authentication and session behavior can create access regressions.',
            korean: '인증과 세션 동작 변경은 접근 권한 회귀를 만들 수 있습니다.',
          ),
          recommendation: _localized(
            language,
            english: 'Verify success, failure, and permission-denied paths.',
            korean: '성공, 실패, 권한 거부 경로를 검증하세요.',
          ),
        ),
      );
    }

    if (_anyContains(lowerFiles, const ['payment', 'checkout', 'billing'])) {
      findings.add(
        _finding(
          title: _localized(
            language,
            english: 'Payment flow changed',
            korean: '결제 흐름 변경',
          ),
          severity: RiskLevel.high,
          filePath: _firstMatchingFile(changedFiles, const [
            'payment',
            'checkout',
            'billing',
          ]),
          description: _localized(
            language,
            english: 'Payment changes can affect billing correctness.',
            korean: '결제 변경은 과금 정확도에 영향을 줄 수 있습니다.',
          ),
          recommendation: _localized(
            language,
            english: 'Verify amount, retry, failure, and rollback behavior.',
            korean: '금액, 재시도, 실패, 롤백 동작을 검증하세요.',
          ),
        ),
      );
    }

    if (_anyContains(lowerFiles, const ['delete', 'remove', 'destroy']) ||
        lowerDiff.contains('delete') ||
        lowerDiff.contains('remove') ||
        lowerDiff.contains('drop table')) {
      findings.add(
        _finding(
          title: _localized(
            language,
            english: 'Deletion behavior changed',
            korean: '삭제 동작 변경',
          ),
          severity: RiskLevel.high,
          filePath: _firstMatchingFile(changedFiles, const [
            'delete',
            'remove',
            'destroy',
          ]),
          description: _localized(
            language,
            english: 'Deletion changes can cause irreversible data loss.',
            korean: '삭제 변경은 되돌릴 수 없는 데이터 손실을 만들 수 있습니다.',
          ),
          recommendation: _localized(
            language,
            english: 'Verify guardrails, authorization, and recovery behavior.',
            korean: '보호 장치, 권한 검사, 복구 동작을 검증하세요.',
          ),
        ),
      );
    }

    if (_anyContains(lowerFiles, const ['migration', 'migrations'])) {
      findings.add(
        _finding(
          title: _localized(
            language,
            english: 'Database migration changed',
            korean: '데이터베이스 마이그레이션 변경',
          ),
          severity: RiskLevel.high,
          filePath: _firstMatchingFile(changedFiles, const [
            'migration',
            'migrations',
          ]),
          description: _localized(
            language,
            english: 'Migration changes can affect existing local data.',
            korean: '마이그레이션 변경은 기존 로컬 데이터에 영향을 줄 수 있습니다.',
          ),
          recommendation: _localized(
            language,
            english: 'Verify migration, rollback, and fresh database paths.',
            korean: '마이그레이션, 롤백, 새 데이터베이스 경로를 검증하세요.',
          ),
        ),
      );
    }

    if (_anyContains(lowerFiles, const ['.env', 'environment', 'config'])) {
      findings.add(
        _finding(
          title: _localized(
            language,
            english: 'Environment configuration changed',
            korean: '환경 설정 변경',
          ),
          severity: RiskLevel.medium,
          filePath: _firstMatchingFile(changedFiles, const [
            '.env',
            'environment',
            'config',
          ]),
          description: _localized(
            language,
            english:
                'Environment changes can break local or release configuration.',
            korean: '환경 변경은 로컬 또는 릴리스 설정을 깨뜨릴 수 있습니다.',
          ),
          recommendation: _localized(
            language,
            english:
                'Verify documented defaults and missing-variable behavior.',
            korean: '문서화된 기본값과 누락 변수 동작을 검증하세요.',
          ),
        ),
      );
    }

    if (_lineCount(gitDiff) > largeDiffLineThreshold) {
      findings.add(
        _finding(
          title: _localized(language, english: 'Large diff', korean: '큰 diff'),
          severity: RiskLevel.medium,
          filePath: changedFiles.isEmpty ? 'git diff' : changedFiles.first,
          description: _localized(
            language,
            english:
                'Large diffs are harder to review and can hide unrelated changes.',
            korean: '큰 diff는 리뷰하기 어렵고 관련 없는 변경을 숨길 수 있습니다.',
          ),
          recommendation: _localized(
            language,
            english:
                'Split unrelated changes and verify the affected workflows.',
            korean: '관련 없는 변경을 분리하고 영향을 받는 워크플로를 검증하세요.',
          ),
        ),
      );
    }

    if (lowerFiles.any(_isDependencyManifest)) {
      findings.add(
        _finding(
          title: _localized(
            language,
            english: 'Dependency manifest changed',
            korean: '의존성 매니페스트 변경',
          ),
          severity: RiskLevel.medium,
          filePath: changedFiles.firstWhere(
            (file) => _isDependencyManifest(file.toLowerCase()),
          ),
          description: _localized(
            language,
            english: 'Dependency updates can alter runtime or build behavior.',
            korean: '의존성 업데이트는 런타임이나 빌드 동작을 바꿀 수 있습니다.',
          ),
          recommendation: _localized(
            language,
            english:
                'Run dependency resolution, tests, and any affected build checks.',
            korean: '의존성 해석, 테스트, 영향을 받는 빌드 검사를 실행하세요.',
          ),
        ),
      );
    }

    if (baselineDirty) {
      findings.add(
        _finding(
          title: _localized(
            language,
            english: 'Low reliability baseline',
            korean: '낮은 신뢰도의 베이스라인',
          ),
          severity: RiskLevel.medium,
          filePath: 'worktree',
          description: _localized(
            language,
            english:
                'The session started from a dirty worktree, so the diff may include pre-existing changes.',
            korean: '세션이 dirty worktree에서 시작되어 diff에 기존 변경사항이 섞였을 수 있습니다.',
          ),
          recommendation: _localized(
            language,
            english:
                'Treat attribution as low reliability and inspect baseline status.',
            korean: '변경 귀속을 낮은 신뢰도로 보고 baseline 상태를 확인하세요.',
          ),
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

String _localized(
  ReviewLanguage language, {
  required String english,
  required String korean,
}) {
  return language == ReviewLanguage.korean ? korean : english;
}
