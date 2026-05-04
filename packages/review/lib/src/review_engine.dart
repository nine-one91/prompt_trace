import 'package:prompt_trace_core/core.dart';

import 'prompt_suggestions.dart';
import 'rule_checks.dart';

final class ReviewEngine {
  const ReviewEngine({
    DiffRuleChecks ruleChecks = const DiffRuleChecks(),
    PromptSuggestions promptSuggestions = const PromptSuggestions(),
  }) : _ruleChecks = ruleChecks,
       _promptSuggestions = promptSuggestions;

  final DiffRuleChecks _ruleChecks;
  final PromptSuggestions _promptSuggestions;

  Review review({required Session session, required SessionResult result}) {
    final ruleResult = _ruleChecks.evaluate(
      changedFiles: result.changedFiles,
      gitDiff: result.gitDiff,
      baselineDirty: session.baselineDirty,
    );
    final findings = [
      ...ruleResult.findings,
      ..._capturedCommandFindings(result.capturedCommands),
    ];
    final suggestions = _promptSuggestions.generate(session.prompt);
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

List<ReviewFinding> _capturedCommandFindings(List<CapturedCommand> commands) {
  return commands
      .where((command) => command.exitCode != null && command.exitCode != 0)
      .map(
        (command) => ReviewFinding(
          title: 'Captured command failed',
          severity: RiskLevel.medium,
          filePath: 'captured command',
          description:
              'Command `${command.command}` exited with code ${command.exitCode}.',
          recommendation:
              'Inspect command output and rerun verification after fixes.',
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
  required int changedFilesCount,
  required RiskLevel riskLevel,
  required int findingsCount,
  required int missingTestsCount,
}) {
  return 'Reviewed $changedFilesCount changed files with ${riskLevel.name} risk, '
      '$findingsCount findings, and $missingTestsCount missing test signals.';
}
