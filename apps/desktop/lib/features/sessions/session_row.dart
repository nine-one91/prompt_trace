import 'package:flutter/material.dart';
import 'package:prompt_trace_core/core.dart';

import '../../theme/prompt_trace_theme.dart';
import 'reliability_indicator.dart';
import 'risk_badge.dart';

class SessionRow extends StatefulWidget {
  const SessionRow({
    required this.record,
    required this.selected,
    this.onSelect,
    super.key,
  });

  static const height = 44.0;
  static const tableWidth = 760.0;

  final SessionRecord record;
  final bool selected;
  final ValueChanged<String>? onSelect;

  @override
  State<SessionRow> createState() => _SessionRowState();
}

class _SessionRowState extends State<SessionRow> {
  late final FocusNode _focusNode;
  var _hovered = false;
  var _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: 'session-row-${widget.record.session.id}',
    );
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.record.session;
    final background = widget.selected
        ? PromptTraceColors.bgElevated
        : _hovered || _focused
        ? PromptTraceColors.bgSurface
        : Colors.transparent;

    return SizedBox(
      key: ValueKey('session-row-${session.id}'),
      height: SessionRow.height,
      width: SessionRow.tableWidth,
      child: Focus(
        focusNode: _focusNode,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Semantics(
            button: true,
            selected: widget.selected,
            label: session.prompt,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                _focusNode.requestFocus();
                widget.onSelect?.call(session.id);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: background,
                  border: Border(
                    left: BorderSide(
                      color: _focused || widget.selected
                          ? PromptTraceColors.borderFocus
                          : Colors.transparent,
                      width: 2,
                    ),
                    bottom: const BorderSide(
                      color: PromptTraceColors.borderMuted,
                    ),
                  ),
                ),
                child: _SessionRowContent(record: widget.record),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionRowContent extends StatelessWidget {
  const _SessionRowContent({required this.record});

  final SessionRecord record;

  @override
  Widget build(BuildContext context) {
    final session = record.session;
    final result = record.result;
    final review = record.review;
    final reliability =
        result?.reliability ??
        SessionResult.reliabilityForBaseline(
          baselineDirty: session.baselineDirty,
        );
    final riskLevel = review?.riskLevel ?? RiskLevel.low;

    return Row(
      children: [
        _Cell(width: 48, child: _MetaText(_formatTime(session.startedAt))),
        _Gap(),
        _Cell(
          width: 128,
          child: _MetaText('${session.provider} / ${session.model}'),
        ),
        _Gap(),
        Expanded(
          child: Text(
            _promptSummary(session.prompt),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: PromptTraceColors.textPrimary,
              fontSize: 13,
            ),
          ),
        ),
        _Gap(),
        _Cell(width: 56, child: _MetaText(_fileCountLabel(result))),
        _Gap(),
        _Cell(width: 62, child: _MetaText(_latencyLabel(session.latencyMs))),
        _Gap(),
        _Cell(width: 74, child: RiskBadge(riskLevel: riskLevel)),
        _Gap(),
        _Cell(width: 82, child: _MetaText(review?.status.name ?? 'pending')),
        _Gap(),
        _Cell(
          width: 118,
          child: ReliabilityIndicator(reliability: reliability),
        ),
      ],
    );
  }

  String _formatTime(DateTime startedAt) {
    final localTime = startedAt.toLocal();
    return '${_twoDigits(localTime.hour)}:${_twoDigits(localTime.minute)}';
  }

  String _promptSummary(String prompt) {
    final summary = prompt.trim().replaceAll(RegExp(r'\s+'), ' ');
    return summary.isEmpty ? '(empty prompt)' : summary;
  }

  String _fileCountLabel(SessionResult? result) {
    if (result == null) {
      return '0 files';
    }

    final count = result.changedFiles.length + result.untrackedFiles.length;
    return count == 1 ? '1 file' : '$count files';
  }

  String _latencyLabel(int? latencyMs) {
    if (latencyMs == null) {
      return '--';
    }

    final duration = Duration(milliseconds: latencyMs);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    if (minutes == 0) {
      return '${seconds}s';
    }

    return '${minutes}m ${_twoDigits(seconds)}s';
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');
}

class _Cell extends StatelessWidget {
  const _Cell({required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: width, child: child);
  }
}

class _Gap extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const SizedBox(width: 8);
  }
}

class _MetaText extends StatelessWidget {
  const _MetaText(this.value);

  final String value;

  @override
  Widget build(BuildContext context) {
    return Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(
        context,
      ).textTheme.labelMedium?.copyWith(color: PromptTraceColors.textSecondary),
    );
  }
}
