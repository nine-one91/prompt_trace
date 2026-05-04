import 'package:prompt_trace_core/core.dart';

import 'prompt_suggestions.dart';
import 'review_language.dart';
import 'rule_checks.dart';

final class ReviewEngine {
  const ReviewEngine({
    this.language = ReviewLanguage.english,
    DiffRuleChecks? ruleChecks,
    PromptSuggestions? promptSuggestions,
  }) : _ruleChecks = ruleChecks,
       _promptSuggestions = promptSuggestions;

  final ReviewLanguage language;
  final DiffRuleChecks? _ruleChecks;
  final PromptSuggestions? _promptSuggestions;

  Review review({required Session session, required SessionResult result}) {
    final ruleChecks = _ruleChecks ?? DiffRuleChecks(language: language);
    final promptSuggestions =
        _promptSuggestions ?? PromptSuggestions(language: language);
    final ruleResult = ruleChecks.evaluate(
      changedFiles: result.changedFiles,
      gitDiff: result.gitDiff,
      baselineDirty: session.baselineDirty,
    );
    final findings = [
      ...ruleResult.findings,
      ..._capturedCommandFindings(result.capturedCommands, language),
    ];
    final suggestions = promptSuggestions.generate(session.prompt);
    final riskLevel = _riskLevelFor(findings);

    return Review.completed(
      id: '${session.id}-review',
      sessionId: session.id,
      requirementScore: _requirementScore(
        findings: findings,
        missingTests: ruleResult.missingTests,
        promptSuggestions: suggestions,
      ),
      riskLevel: riskLevel,
      summary: _summary(
        language: language,
        changedFilesCount: result.changedFiles.length,
        riskLevel: riskLevel,
        findingsCount: findings.length,
        missingTestsCount: ruleResult.missingTests.length,
      ),
      findings: findings,
      missingTests: ruleResult.missingTests,
      promptSuggestions: suggestions,
      reviewer: 'rule-based',
      createdAt: result.createdAt,
    );
  }
}

List<ReviewFinding> _capturedCommandFindings(
  List<CapturedCommand> commands,
  ReviewLanguage language,
) {
  return commands
      .where((command) => command.exitCode != null && command.exitCode != 0)
      .map(
        (command) => ReviewFinding(
          title: _localized(
            language,
            english: 'Captured command failed',
            korean: '수집된 명령어 실패',
          ),
          severity: RiskLevel.medium,
          filePath: 'captured command',
          description: _localized(
            language,
            english:
                'Command `${command.command}` exited with code ${command.exitCode}.',
            korean:
                '명령어 `${command.command}`가 종료 코드 ${command.exitCode}로 실패했습니다.',
          ),
          recommendation: _localized(
            language,
            english:
                'Inspect command output and rerun verification after fixes.',
            korean: '명령어 출력을 확인하고 수정 후 검증을 다시 실행하세요.',
          ),
        ),
      )
      .toList(growable: false);
}

RiskLevel _riskLevelFor(List<ReviewFinding> findings) {
  if (findings.any((finding) => finding.severity == RiskLevel.high)) {
    return RiskLevel.high;
  }

  if (findings.any((finding) => finding.severity == RiskLevel.medium)) {
    return RiskLevel.medium;
  }

  return RiskLevel.low;
}

int _requirementScore({
  required List<ReviewFinding> findings,
  required List<String> missingTests,
  required List<String> promptSuggestions,
}) {
  var score = 100;

  for (final finding in findings) {
    score -= switch (finding.severity) {
      RiskLevel.low => 5,
      RiskLevel.medium => 10,
      RiskLevel.high => 20,
    };
  }

  score -= missingTests.length * 10;
  score -= promptSuggestions.length * 3;

  if (score < 0) {
    return 0;
  }

  if (score > 100) {
    return 100;
  }

  return score;
}

String _summary({
  required ReviewLanguage language,
  required int changedFilesCount,
  required RiskLevel riskLevel,
  required int findingsCount,
  required int missingTestsCount,
}) {
  if (language == ReviewLanguage.korean) {
    return '변경 파일 $changedFilesCount개를 ${_riskLabel(riskLevel)} 위험도로 검토했습니다. '
        '발견 사항 $findingsCount개, 테스트 신호 누락 $missingTestsCount개입니다.';
  }

  return 'Reviewed $changedFilesCount changed files with ${riskLevel.name} risk, '
      '$findingsCount findings, and $missingTestsCount missing test signals.';
}

String _riskLabel(RiskLevel riskLevel) {
  return switch (riskLevel) {
    RiskLevel.low => '낮은',
    RiskLevel.medium => '중간',
    RiskLevel.high => '높은',
  };
}

String _localized(
  ReviewLanguage language, {
  required String english,
  required String korean,
}) {
  return language == ReviewLanguage.korean ? korean : english;
}
