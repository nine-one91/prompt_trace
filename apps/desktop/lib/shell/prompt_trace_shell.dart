import 'package:flutter/material.dart';
import 'package:prompt_trace_core/core.dart';

import '../features/settings/claude_settings_target_picker.dart';
import '../features/settings/hook_status.dart';
import '../features/settings/hook_status_controller.dart';
import '../features/settings/prompt_trace_settings_store.dart';
import '../features/settings/settings_view.dart';
import '../features/sessions/session_detail_view.dart';
import '../features/sessions/session_list_controller.dart';
import '../features/sessions/session_list_view.dart';
import '../features/sessions/session_repository_provider.dart';
import '../theme/prompt_trace_theme.dart';

class PromptTraceShell extends StatefulWidget {
  const PromptTraceShell({
    super.key,
    this.databasePath,
    this.promptTraceRootPath,
    this.claudeSettingsPath,
  });

  static const double _sidebarWidth = 220;
  static const double _sessionListWidth = 420;

  final String? databasePath;
  final String? promptTraceRootPath;
  final String? claudeSettingsPath;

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
          Expanded(
            child: _MainPane(
              selectedSection: _selectedSection,
              databasePath: widget.databasePath,
              promptTraceRootPath: widget.promptTraceRootPath,
              claudeSettingsPath: widget.claudeSettingsPath,
            ),
          ),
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
  const _MainPane({
    required this.selectedSection,
    this.databasePath,
    this.promptTraceRootPath,
    this.claudeSettingsPath,
  });

  final _ShellSection selectedSection;
  final String? databasePath;
  final String? promptTraceRootPath;
  final String? claudeSettingsPath;

  @override
  Widget build(BuildContext context) {
    return switch (selectedSection) {
      _ShellSection.sessions => _SessionWorkspace(databasePath: databasePath),
      _ShellSection.reviews => const _ReviewsPlaceholder(),
      _ShellSection.settings => _SettingsWorkspace(
        databasePath: databasePath,
        promptTraceRootPath: promptTraceRootPath,
        claudeSettingsPath: claudeSettingsPath,
      ),
    };
  }
}

class _SettingsWorkspace extends StatefulWidget {
  const _SettingsWorkspace({
    this.databasePath,
    this.promptTraceRootPath,
    this.claudeSettingsPath,
  });

  final String? databasePath;
  final String? promptTraceRootPath;
  final String? claudeSettingsPath;

  @override
  State<_SettingsWorkspace> createState() => _SettingsWorkspaceState();
}

class _SettingsWorkspaceState extends State<_SettingsWorkspace> {
  final ClaudeSettingsTargetPicker _settingsTargetPicker =
      const ClaudeSettingsTargetPicker();

  late final String _promptTraceRootPath;
  late final PromptTraceSettingsStore _settingsStore;
  late String _claudeSettingsPath;
  HookStatus? _status;
  var _installing = false;
  String? _installMessage;

  @override
  void initState() {
    super.initState();
    _promptTraceRootPath =
        widget.promptTraceRootPath ??
        HookStatusController.inferPromptTraceRootPath();
    _settingsStore = PromptTraceSettingsStore(
      promptTraceRootPath: _promptTraceRootPath,
    );
    _claudeSettingsPath =
        widget.claudeSettingsPath ??
        '$_promptTraceRootPath/.claude/settings.local.json';
    _loadSettings();
  }

  HookStatusController _controller() {
    final controller = HookStatusController.forPromptTraceProject(
      promptTraceRootPath: _promptTraceRootPath,
      claudeSettingsPath: _claudeSettingsPath,
    );
    final databasePath = widget.databasePath;
    if (databasePath == null || databasePath == controller.sqliteDbPath) {
      return controller;
    }

    return HookStatusController(
      hookCliPath: controller.hookCliPath,
      sqliteDbPath: databasePath,
      claudeSettingsPath: _claudeSettingsPath,
    );
  }

  Future<void> _refreshStatus() async {
    final status = await _controller().check();
    if (!mounted) {
      return;
    }

    setState(() => _status = status);
  }

  Future<void> _loadSettings() async {
    final settings = await _settingsStore.load();
    if (!mounted) {
      return;
    }

    final savedClaudeSettingsPath = settings.claudeSettingsPath;
    if (widget.claudeSettingsPath == null &&
        savedClaudeSettingsPath != null &&
        savedClaudeSettingsPath.isNotEmpty) {
      setState(() => _claudeSettingsPath = savedClaudeSettingsPath);
    }
    await _refreshStatus();
  }

  Future<void> _chooseClaudeSettingsTarget() async {
    final selectedPath = await _settingsTargetPicker.pick();
    if (!mounted || selectedPath == null) {
      return;
    }

    final claudeSettingsPath =
        HookStatusController.claudeSettingsPathForSelection(selectedPath);
    setState(() {
      _claudeSettingsPath = claudeSettingsPath;
      _status = null;
      _installMessage = null;
    });

    try {
      await _settingsStore.save(
        PromptTraceSettings(claudeSettingsPath: claudeSettingsPath),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _installMessage = 'Save failed: $error');
      return;
    }

    await _refreshStatus();
  }

  Future<void> _installHook() async {
    setState(() {
      _installing = true;
      _installMessage = null;
    });

    try {
      final status = await _controller().install();
      if (!mounted) {
        return;
      }
      setState(() {
        _status = status;
        _installMessage = 'Claude Code hook installed.';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _installMessage = 'Install failed: $error');
    } finally {
      if (mounted) {
        setState(() => _installing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final status =
        _status ??
        HookStatus(
          claudeHookState: ClaudeHookState.notInstalled,
          hookCliPath: _controller().hookCliPath,
          sqliteDbPath: _controller().sqliteDbPath,
          claudeSettingsPath: _claudeSettingsPath,
        );

    return SettingsView(
      status: status,
      onChooseClaudeSettingsTarget: _chooseClaudeSettingsTarget,
      onInstallHook: _installHook,
      installing: _installing,
      installMessage: _installMessage,
    );
  }
}

class _SessionWorkspace extends StatefulWidget {
  const _SessionWorkspace({this.databasePath});

  final String? databasePath;

  @override
  State<_SessionWorkspace> createState() => _SessionWorkspaceState();
}

class _SessionWorkspaceState extends State<_SessionWorkspace> {
  SessionRepositoryHandle? _repositoryHandle;
  SessionListController? _listController;
  List<SessionRecord> _records = const <SessionRecord>[];
  String? _selectedSessionId;

  @override
  void initState() {
    super.initState();
    _openRepository();
  }

  @override
  void didUpdateWidget(_SessionWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.databasePath != widget.databasePath) {
      _closeRepository();
      _records = const <SessionRecord>[];
      _selectedSessionId = null;
      _openRepository();
    }
  }

  @override
  void dispose() {
    _closeRepository();
    super.dispose();
  }

  void _openRepository() {
    final databasePath = widget.databasePath;
    if (databasePath == null) {
      return;
    }

    _repositoryHandle = const SessionRepositoryProvider().open(
      databasePath: databasePath,
    );
    _listController = SessionListController(
      repository: _repositoryHandle!.repository,
    )..addListener(_syncListState);
    _loadSessions();
  }

  void _closeRepository() {
    final controller = _listController;
    if (controller != null) {
      controller.removeListener(_syncListState);
      controller.dispose();
    }
    _listController = null;
    _repositoryHandle?.close();
    _repositoryHandle = null;
  }

  Future<void> _loadSessions() async {
    final controller = _listController;
    if (controller == null) {
      return;
    }

    await controller.load();
    if (!mounted || controller.records.isEmpty) {
      return;
    }

    if (controller.selectedSessionId == null) {
      controller.selectSession(controller.records.first.session.id);
    }
  }

  void _syncListState() {
    final controller = _listController;
    if (controller == null || !mounted) {
      return;
    }

    setState(() {
      _records = controller.records;
      _selectedSessionId = controller.selectedSessionId;
    });
  }

  void _selectSession(String sessionId) {
    _listController?.selectSession(sessionId);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _SessionListPane(
          records: _records,
          selectedSessionId: _selectedSessionId,
          onSelectSession: _selectSession,
        ),
        const VerticalDivider(width: 1, color: PromptTraceColors.borderDefault),
        Expanded(child: _SessionDetailPane(record: _selectedRecord)),
      ],
    );
  }

  SessionRecord? get _selectedRecord {
    final selectedSessionId = _selectedSessionId;
    if (selectedSessionId == null) {
      return null;
    }

    for (final record in _records) {
      if (record.session.id == selectedSessionId) {
        return record;
      }
    }

    return null;
  }
}

class _SessionListPane extends StatelessWidget {
  const _SessionListPane({
    required this.records,
    required this.selectedSessionId,
    required this.onSelectSession,
  });

  final List<SessionRecord> records;
  final String? selectedSessionId;
  final ValueChanged<String> onSelectSession;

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
              Expanded(
                child: SessionListView(
                  records: records,
                  selectedSessionId: selectedSessionId,
                  onSelect: onSelectSession,
                ),
              ),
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
  const _SessionDetailPane({required this.record});

  final SessionRecord? record;

  @override
  Widget build(BuildContext context) {
    return SessionDetailView(record: record);
  }
}

enum _ShellSection { sessions, reviews, settings }
