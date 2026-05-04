import 'package:flutter/material.dart';
import 'package:prompt_trace_core/core.dart';

import '../../theme/prompt_trace_theme.dart';

class RiskBadge extends StatelessWidget {
  const RiskBadge({required this.riskLevel, super.key});

  final RiskLevel riskLevel;

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(riskLevel);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.34)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          riskLevel.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Color _colorFor(RiskLevel riskLevel) {
    return switch (riskLevel) {
      RiskLevel.low => PromptTraceColors.riskLow,
      RiskLevel.medium => PromptTraceColors.riskMedium,
      RiskLevel.high => PromptTraceColors.riskHigh,
    };
  }
}
