import 'package:flutter/material.dart';

import '../features/sessions/session_detail_view.dart';
import '../features/sessions/session_list_view.dart';
import '../theme/prompt_trace_theme.dart';

class PromptTraceShell extends StatelessWidget {
  const PromptTraceShell({super.key});

  static const double _sidebarWidth = 220;
  static const double _sessionListWidth = 420;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: const [
          _Sidebar(),
          VerticalDivider(width: 1, color: PromptTraceColors.borderDefault),
          _SessionListPane(),
          VerticalDivider(width: 1, color: PromptTraceColors.borderDefault),
          Expanded(child: _SessionDetailPane()),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: PromptTraceShell._sidebarWidth,
      child: ColoredBox(
        color: PromptTraceColors.bgSurface,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PromptTrace',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 28),
              const _NavItem(label: 'Sessions', selected: true),
              const _NavItem(label: 'Reviews'),
              const _NavItem(label: 'Settings'),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.label, this.selected = false});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: selected ? PromptTraceColors.bgElevated : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        border: selected
            ? Border.all(color: PromptTraceColors.borderDefault)
            : null,
      ),
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: selected
              ? PromptTraceColors.textPrimary
              : PromptTraceColors.textSecondary,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}

class _SessionListPane extends StatelessWidget {
  const _SessionListPane();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: PromptTraceShell._sessionListWidth,
      child: ColoredBox(
        color: PromptTraceColors.bgPage,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sessions', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              const Expanded(child: SessionListView(records: [])),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionDetailPane extends StatelessWidget {
  const _SessionDetailPane();

  @override
  Widget build(BuildContext context) {
    return const SessionDetailView();
  }
}
