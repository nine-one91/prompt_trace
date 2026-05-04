import 'package:flutter/material.dart';

import '../../theme/prompt_trace_theme.dart';

class PromptPanel extends StatelessWidget {
  const PromptPanel({required this.prompt, super.key});

  final String prompt;

  @override
  Widget build(BuildContext context) {
    return _PanelFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Original Prompt',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              child: SelectableText(
                prompt.isEmpty ? 'No prompt captured.' : prompt,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: PromptTraceColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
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
