import 'package:flutter/material.dart';

import '../features/settings/hook_status.dart';
import '../features/settings/settings_view.dart';
import '../features/sessions/session_detail_view.dart';
import '../features/sessions/session_list_view.dart';
import '../theme/prompt_trace_theme.dart';

class PromptTraceShell extends StatefulWidget {
  const PromptTraceShell({super.key});

  static const double _sidebarWidth = 220;
  static const double _sessionListWidth = 420;

  @override
  State<PromptTraceShell> createState() => _PromptTraceShellState();
}

class _PromptTraceShellState extends State<PromptTraceShell> {
  var _selectedSection = _ShellSection.sessions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          _Sidebar(
            selectedSection: _selectedSection,
            onSectionSelected: (section) {
              setState(() => _selectedSection = section);
            },
          ),
          const VerticalDivider(
            width: 1,
            color: PromptTraceColors.borderDefault,
          ),
          Expanded(child: _MainPane(selectedSection: _selectedSection)),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.selectedSection,
    required this.onSectionSelected,
  });

  final _ShellSection selectedSection;
  final ValueChanged<_ShellSection> onSectionSelected;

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
              _NavItem(
                label: 'Sessions',
                selected: selectedSection == _ShellSection.sessions,
                onTap: () => onSectionSelected(_ShellSection.sessions),
              ),
              _NavItem(
                label: 'Reviews',
                selected: selectedSection == _ShellSection.reviews,
                onTap: () => onSectionSelected(_ShellSection.reviews),
              ),
              _NavItem(
                label: 'Settings',
                selected: selectedSection == _ShellSection.settings,
                onTap: () => onSectionSelected(_ShellSection.settings),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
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
      ),
    );
  }
}

class _MainPane extends StatelessWidget {
  const _MainPane({required this.selectedSection});

  final _ShellSection selectedSection;

  @override
  Widget build(BuildContext context) {
    return switch (selectedSection) {
      _ShellSection.sessions => const _SessionWorkspace(),
      _ShellSection.reviews => const _ReviewsPlaceholder(),
      _ShellSection.settings => SettingsView(status: HookStatus.defaults()),
    };
  }
}

class _SessionWorkspace extends StatelessWidget {
  const _SessionWorkspace();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        _SessionListPane(),
        VerticalDivider(width: 1, color: PromptTraceColors.borderDefault),
        Expanded(child: _SessionDetailPane()),
      ],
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

class _ReviewsPlaceholder extends StatelessWidget {
  const _ReviewsPlaceholder();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: PromptTraceColors.bgSubtle,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text('Reviews', style: Theme.of(context).textTheme.titleLarge),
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

enum _ShellSection { sessions, reviews, settings }
