import 'package:flutter/material.dart';
import 'package:prompt_trace_core/core.dart';

import '../../theme/prompt_trace_theme.dart';
import 'session_list_empty_state.dart';
import 'session_row.dart';

class SessionListView extends StatefulWidget {
  const SessionListView({
    required this.records,
    this.selectedSessionId,
    this.onSelect,
    super.key,
  });

  final List<SessionRecord> records;
  final String? selectedSessionId;
  final ValueChanged<String>? onSelect;

  @override
  State<SessionListView> createState() => _SessionListViewState();
}

class _SessionListViewState extends State<SessionListView> {
  late final ScrollController _horizontalScrollController;

  @override
  void initState() {
    super.initState();
    _horizontalScrollController = ScrollController();
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.records.isEmpty) {
      return const SessionListEmptyState();
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: PromptTraceColors.borderMuted),
          bottom: BorderSide(color: PromptTraceColors.borderMuted),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tableWidth = constraints.maxWidth > SessionRow.tableWidth
              ? constraints.maxWidth
              : SessionRow.tableWidth;

          return Scrollbar(
            controller: _horizontalScrollController,
            child: SingleChildScrollView(
              controller: _horizontalScrollController,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: tableWidth,
                child: Column(
                  children: [
                    const _SessionListHeader(),
                    Expanded(
                      child: ListView.builder(
                        primary: false,
                        itemCount: widget.records.length,
                        itemBuilder: (context, index) {
                          final record = widget.records[index];
                          return SessionRow(
                            record: record,
                            selected:
                                widget.selectedSessionId == record.session.id,
                            onSelect: widget.onSelect,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SessionListHeader extends StatelessWidget {
  const _SessionListHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      width: SessionRow.tableWidth,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: PromptTraceColors.bgSurface,
        border: Border(
          bottom: BorderSide(color: PromptTraceColors.borderDefault),
        ),
      ),
      child: Row(
        children: const [
          _HeaderCell(width: 48, label: 'Time'),
          _HeaderGap(),
          _HeaderCell(width: 128, label: 'Provider'),
          _HeaderGap(),
          Expanded(child: _HeaderText('Prompt')),
          _HeaderGap(),
          _HeaderCell(width: 56, label: 'Files'),
          _HeaderGap(),
          _HeaderCell(width: 62, label: 'Latency'),
          _HeaderGap(),
          _HeaderCell(width: 74, label: 'Risk'),
          _HeaderGap(),
          _HeaderCell(width: 82, label: 'Review'),
          _HeaderGap(),
          _HeaderCell(width: 118, label: 'Reliability'),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell({required this.width, required this.label});

  final double width;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: width, child: _HeaderText(label));
  }
}

class _HeaderGap extends StatelessWidget {
  const _HeaderGap();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(width: 8);
  }
}

class _HeaderText extends StatelessWidget {
  const _HeaderText(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: PromptTraceColors.textMuted,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
