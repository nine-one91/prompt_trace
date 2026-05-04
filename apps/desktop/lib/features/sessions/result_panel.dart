import 'package:flutter/material.dart';
import 'package:prompt_trace_core/core.dart';

import '../../theme/prompt_trace_theme.dart';
import 'diff_viewer.dart';

class ResultPanel extends StatelessWidget {
  const ResultPanel({required this.result, super.key});

  final SessionResult? result;

  @override
  Widget build(BuildContext context) {
    final result = this.result;
    return _PanelFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Result', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          if (result == null)
            Text(
              'No result captured yet.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else ...[
            _ClaudeResponse(responseText: result.responseText),
            const SizedBox(height: 10),
            _FileList(title: 'Changed Files', files: result.changedFiles),
            const SizedBox(height: 10),
            _FileList(title: 'Untracked Files', files: result.untrackedFiles),
            const SizedBox(height: 12),
            Expanded(
              child: DiffViewer(
                diffText: result.gitDiff,
                untrackedFiles: result.untrackedFiles,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClaudeResponse extends StatelessWidget {
  const _ClaudeResponse({required this.responseText});

  final String responseText;

  @override
  Widget build(BuildContext context) {
    final text = responseText.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Claude Response',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: PromptTraceColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 64),
          child: SingleChildScrollView(
            child: SelectableText(
              text.isEmpty ? 'No Claude response captured.' : text,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: PromptTraceColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FileList extends StatelessWidget {
  const _FileList({required this.title, required this.files});

  final String title;
  final List<String> files;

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
        const SizedBox(height: 4),
        if (files.isEmpty)
          Text('None', style: Theme.of(context).textTheme.labelMedium)
        else
          for (final file in files)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: SelectableText(
                file,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: PromptTraceColors.textSecondary,
                  fontFamily: 'monospace',
                ),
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
