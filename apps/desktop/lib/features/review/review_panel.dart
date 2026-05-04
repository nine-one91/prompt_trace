import 'package:flutter/material.dart';
import 'package:prompt_trace_core/core.dart';

import '../../theme/prompt_trace_theme.dart';
import '../sessions/risk_badge.dart';

class ReviewPanel extends StatelessWidget {
  const ReviewPanel({required this.review, super.key});

  final Review? review;

  @override
  Widget build(BuildContext context) {
    final review = this.review;
    return _PanelFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('AI Review', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          if (review == null)
            const _ReviewPending()
          else if (review.status == ReviewStatus.failed)
            _ReviewFailed(errorMessage: review.errorMessage)
          else if (review.status == ReviewStatus.pending)
            const _ReviewPending()
          else
            _CompletedReview(review: review),
        ],
      ),
    );
  }
}

class _CompletedReview extends StatelessWidget {
  const _CompletedReview({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    final riskLevel = review.riskLevel ?? RiskLevel.low;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${review.requirementScore ?? 0}/100',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            RiskBadge(riskLevel: riskLevel),
            Text(
              review.reviewer,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
        const SizedBox(height: 12),
        SelectableText(
          review.summary,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: PromptTraceColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        _SectionTitle('Findings'),
        if (review.findings.isEmpty)
          Text('No findings.', style: Theme.of(context).textTheme.bodyMedium)
        else
          for (final finding in review.findings) _FindingTile(finding: finding),
        const SizedBox(height: 12),
        _SectionTitle('Missing Tests'),
        if (review.missingTests.isEmpty)
          Text(
            'No missing tests.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          for (final missingTest in review.missingTests)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: SelectableText(
                missingTest,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
      ],
    );
  }
}

class _FindingTile extends StatelessWidget {
  const _FindingTile({required this.finding});

  final ReviewFinding finding;

  @override
  Widget build(BuildContext context) {
    final location = finding.lineNumber == null
        ? finding.filePath
        : '${finding.filePath}:${finding.lineNumber}';
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PromptTraceColors.bgSubtle,
        border: Border.all(color: PromptTraceColors.borderMuted),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RiskBadge(riskLevel: finding.severity),
              SelectableText(
                finding.title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: PromptTraceColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            location,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(fontFamily: 'monospace'),
          ),
          const SizedBox(height: 8),
          SelectableText(
            finding.description,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 6),
          SelectableText(
            finding.recommendation,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: PromptTraceColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewFailed extends StatelessWidget {
  const _ReviewFailed({required this.errorMessage});

  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Review failed.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: PromptTraceColors.error,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Prompt and diff are still available.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 12),
          SelectableText(
            errorMessage!,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: PromptTraceColors.textSecondary,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ],
    );
  }
}

class _ReviewPending extends StatelessWidget {
  const _ReviewPending();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Review is being generated.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 6),
        Text(
          'Prompt and diff are already available.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(label, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _PanelFrame extends StatelessWidget {
  const _PanelFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PromptTraceColors.bgSurface,
        border: Border.all(color: PromptTraceColors.borderMuted),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}
