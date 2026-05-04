import 'package:flutter/material.dart';
import 'package:prompt_trace_core/core.dart';

import '../../theme/prompt_trace_theme.dart';

class ReliabilityIndicator extends StatelessWidget {
  const ReliabilityIndicator({required this.reliability, super.key});

  final Reliability reliability;

  @override
  Widget build(BuildContext context) {
    final isLow = reliability == Reliability.low;
    return Tooltip(
      message: isLow
          ? 'Low confidence: started with dirty worktree'
          : 'High confidence',
      child: Text(
        isLow ? 'Low confidence' : 'High confidence',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: isLow
              ? PromptTraceColors.warning
              : PromptTraceColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
