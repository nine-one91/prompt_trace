import 'package:flutter/material.dart';
import 'package:prompt_trace_core/core.dart';

import '../../theme/prompt_trace_theme.dart';
import '../review/prompt_suggestions_panel.dart';
import '../review/review_panel.dart';
import 'prompt_panel.dart';
import 'reliability_indicator.dart';
import 'result_panel.dart';

class SessionDetailView extends StatelessWidget {
  const SessionDetailView({this.record, super.key});

  final SessionRecord? record;

  @override
  Widget build(BuildContext context) {
    final record = this.record;
    if (record == null) {
      return const _EmptySessionDetailView();
    }

    return ColoredBox(
      color: PromptTraceColors.bgSubtle,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 720) {
            return _TabbedSessionDetail(record: record);
          }

          return _WideSessionDetail(record: record);
        },
      ),
    );
  }
}

class _WideSessionDetail extends StatelessWidget {
  const _WideSessionDetail({required this.record});

  final SessionRecord record;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              height: 300,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: PromptPanel(prompt: record.session.prompt)),
                  const SizedBox(width: 16),
                  Expanded(child: ResultPanel(result: record.result)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _MetadataPanel(record: record),
            const SizedBox(height: 16),
            ReviewPanel(review: record.review),
            const SizedBox(height: 16),
            PromptSuggestionsPanel(
              originalPrompt: record.session.prompt,
              suggestions: record.review?.promptSuggestions ?? const <String>[],
            ),
          ],
        ),
      ),
    );
  }
}

class _TabbedSessionDetail extends StatelessWidget {
  const _TabbedSessionDetail({required this.record});

  final SessionRecord record;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          Container(
            height: 44,
            color: PromptTraceColors.bgSurface,
            child: TabBar(
              labelColor: PromptTraceColors.textPrimary,
              unselectedLabelColor: PromptTraceColors.textMuted,
              indicatorColor: PromptTraceColors.info,
              tabs: const [
                Tab(text: 'Prompt'),
                Tab(text: 'Result'),
                Tab(text: 'Review'),
                Tab(text: 'Suggestions'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: PromptPanel(prompt: record.session.prompt),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ResultPanel(result: record.result),
                ),
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ReviewPanel(review: record.review),
                ),
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: PromptSuggestionsPanel(
                    originalPrompt: record.session.prompt,
                    suggestions:
                        record.review?.promptSuggestions ?? const <String>[],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetadataPanel extends StatelessWidget {
  const _MetadataPanel({required this.record});

  final SessionRecord record;

  @override
  Widget build(BuildContext context) {
    final session = record.session;
    final result = record.result;
    final reliability =
        result?.reliability ??
        SessionResult.reliabilityForBaseline(
          baselineDirty: session.baselineDirty,
        );
    final fileCount =
        (result?.changedFiles.length ?? 0) +
        (result?.untrackedFiles.length ?? 0);
    final tokenUsage = result?.tokenUsage ?? const TokenUsage();

    return _PanelFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Metadata', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _MetadataItem(label: 'Model', value: session.model),
              _MetadataItem(
                label: 'Latency',
                value: _formatLatency(session.latencyMs),
              ),
              _MetadataItem(label: 'Branch', value: session.branch),
              _MetadataItem(
                label: 'Baseline',
                value: session.baselineDirty
                    ? 'Dirty baseline'
                    : 'Clean baseline',
              ),
              _MetadataItem(label: 'Files', value: _formatFileCount(fileCount)),
              _MetadataItem(
                label: 'Input Tokens',
                value: _formatTokenCount(tokenUsage.inputTokens),
              ),
              _MetadataItem(
                label: 'Output Tokens',
                value: _formatTokenCount(tokenUsage.outputTokens),
              ),
              _MetadataItem(
                label: 'Reliability',
                valueWidget: ReliabilityIndicator(reliability: reliability),
              ),
            ],
          ),
          if (session.baselineDirty) ...[
            const SizedBox(height: 12),
            Text(
              'This session started with existing Git changes.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: PromptTraceColors.warning,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'The diff may include work that was not produced by this prompt.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }

  String _formatLatency(int? latencyMs) {
    if (latencyMs == null) {
      return '--';
    }

    final duration = Duration(milliseconds: latencyMs);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    if (minutes == 0) {
      return '${seconds}s';
    }

    return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
  }

  String _formatFileCount(int fileCount) {
    return fileCount == 1 ? '1 changed file' : '$fileCount changed files';
  }

  String _formatTokenCount(int tokens) {
    return tokens == 0 ? '--' : tokens.toString();
  }
}

class _MetadataItem extends StatelessWidget {
  const _MetadataItem({required this.label, this.value, this.valueWidget});

  final String label;
  final String? value;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: PromptTraceColors.bgSubtle,
        border: Border.all(color: PromptTraceColors.borderMuted),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          valueWidget ??
              SelectableText(
                value ?? '--',
                maxLines: 2,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: PromptTraceColors.textPrimary,
                ),
              ),
        ],
      ),
    );
  }
}

class _EmptySessionDetailView extends StatelessWidget {
  const _EmptySessionDetailView();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: PromptTraceColors.bgSubtle,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: const [
            Expanded(
              child: Row(
                children: [
                  Expanded(child: _EmptyDetailSection(title: 'Prompt')),
                  SizedBox(width: 16),
                  Expanded(child: _EmptyDetailSection(title: 'Result')),
                ],
              ),
            ),
            SizedBox(height: 16),
            _EmptyDetailSection(title: 'Metadata', height: 72),
            SizedBox(height: 16),
            _EmptyDetailSection(title: 'AI Review', height: 112),
            SizedBox(height: 16),
            _EmptyDetailSection(title: 'Prompt Suggestions', height: 96),
          ],
        ),
      ),
    );
  }
}

class _EmptyDetailSection extends StatelessWidget {
  const _EmptyDetailSection({required this.title, this.height});

  final String title;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final content = _PanelFrame(
      child: Align(
        alignment: Alignment.topLeft,
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
    );

    if (height == null) {
      return content;
    }

    return SizedBox(height: height, child: content);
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
