import 'package:flutter/material.dart';

import '../../theme/prompt_trace_theme.dart';

class SessionListEmptyState extends StatelessWidget {
  const SessionListEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PromptTraceColors.bgSurface,
        border: Border.all(color: PromptTraceColors.borderMuted),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'No sessions yet.',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Install the Claude Code hook, then run a prompt.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
