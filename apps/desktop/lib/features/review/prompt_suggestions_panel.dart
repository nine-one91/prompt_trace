import 'package:flutter/material.dart';

import '../../theme/prompt_trace_theme.dart';

class PromptSuggestionsPanel extends StatelessWidget {
  const PromptSuggestionsPanel({
    required this.originalPrompt,
    required this.suggestions,
    super.key,
  });

  final String originalPrompt;
  final List<String> suggestions;

  @override
  Widget build(BuildContext context) {
    return _PanelFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Prompt Suggestions',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          if (suggestions.isEmpty)
            Text(
              'No prompt suggestions yet.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else ...[
            _SuggestionBlock(title: 'Original Prompt', text: originalPrompt),
            const SizedBox(height: 12),
            _SuggestionBlock(title: 'Improved Prompt', text: suggestions.first),
            if (suggestions.length > 1) ...[
              const SizedBox(height: 12),
              _SuggestionBlock(
                title: 'Why this is better',
                text: suggestions.skip(1).join('\n'),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _SuggestionBlock extends StatelessWidget {
  const _SuggestionBlock({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: PromptTraceColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        SelectableText(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: PromptTraceColors.textSecondary,
          ),
        ),
      ],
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
