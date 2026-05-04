import 'package:flutter/material.dart';

import '../../theme/prompt_trace_theme.dart';
import 'hook_status.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({
    required this.status,
    required this.onClaudeSettingsPathChanged,
    required this.onInstallHook,
    this.installing = false,
    this.installMessage,
    super.key,
  });

  final HookStatus status;
  final ValueChanged<String>? onClaudeSettingsPathChanged;
  final Future<void> Function()? onInstallHook;
  final bool installing;
  final String? installMessage;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _claudeSettingsController;

  @override
  void initState() {
    super.initState();
    _claudeSettingsController = TextEditingController(
      text: widget.status.claudeSettingsPath,
    );
  }

  @override
  void didUpdateWidget(SettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status.claudeSettingsPath !=
            widget.status.claudeSettingsPath &&
        _claudeSettingsController.text != widget.status.claudeSettingsPath) {
      _claudeSettingsController.text = widget.status.claudeSettingsPath;
    }
  }

  @override
  void dispose() {
    _claudeSettingsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    return ColoredBox(
      color: PromptTraceColors.bgSubtle,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Settings', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 20),
              _SettingsSection(
                title: 'Capture',
                children: [
                  _StatusRow(
                    label: 'Claude Code Hook',
                    value: status.hookStateLabel,
                    description: status.hookStateDescription,
                    tone: _toneFor(status.claudeHookState),
                  ),
                  _SettingsRow(
                    label: 'Hook CLI path',
                    value: status.hookCliPath,
                  ),
                  _SettingsEditablePathRow(
                    label: 'Claude settings path',
                    controller: _claudeSettingsController,
                    onChanged: widget.onClaudeSettingsPathChanged,
                  ),
                  _InstallHookRow(
                    installing: widget.installing,
                    onInstallHook: widget.onInstallHook,
                    message: widget.installMessage,
                  ),
                ],
              ),
              const _SettingsDivider(),
              _SettingsSection(
                title: 'Storage',
                children: [
                  _SettingsRow(
                    label: 'SQLite DB path',
                    value: status.sqliteDbPath,
                  ),
                ],
              ),
              const _SettingsDivider(),
              _SettingsSection(
                title: 'Review',
                children: [
                  _SettingsRow(
                    label: 'Review Engine',
                    value: status.reviewEngineName,
                  ),
                  _SettingsRow(
                    label: 'External LLM API',
                    value: status.externalLlmLabel,
                    description:
                        'No external API calls are enabled without explicit configuration.',
                  ),
                ],
              ),
              if (status.configuredHookCommand != null) ...[
                const _SettingsDivider(),
                _SettingsSection(
                  title: 'Detected Hook Command',
                  children: [
                    _SettingsRow(
                      label: 'Command',
                      value: status.configuredHookCommand!,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  _StatusTone _toneFor(ClaudeHookState state) {
    return switch (state) {
      ClaudeHookState.installed => _StatusTone.success,
      ClaudeHookState.notInstalled => _StatusTone.warning,
      ClaudeHookState.cliMissing => _StatusTone.error,
      ClaudeHookState.mismatched => _StatusTone.warning,
    };
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        for (final child in children) child,
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.label,
    required this.value,
    this.description,
  });

  final String label;
  final String value;
  final String? description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 180,
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  value,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: PromptTraceColors.textPrimary,
                  ),
                ),
                if (description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    description!,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsEditablePathRow extends StatelessWidget {
  const _SettingsEditablePathRow({
    required this.label,
    required this.controller,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 180,
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              decoration: const InputDecoration(
                isDense: true,
                border: OutlineInputBorder(),
              ),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: PromptTraceColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InstallHookRow extends StatelessWidget {
  const _InstallHookRow({
    required this.installing,
    required this.onInstallHook,
    required this.message,
  });

  final bool installing;
  final Future<void> Function()? onInstallHook;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4, left: 180),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilledButton.icon(
            onPressed: installing || onInstallHook == null
                ? null
                : () {
                    onInstallHook!();
                  },
            icon: const Icon(Icons.build, size: 18),
            label: Text(
              installing ? 'Installing...' : 'Install Claude Code Hook',
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(message!, style: Theme.of(context).textTheme.labelMedium),
          ],
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.value,
    required this.tone,
    this.description,
  });

  final String label;
  final String value;
  final _StatusTone tone;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(tone);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 180,
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    border: Border.all(color: color.withValues(alpha: 0.34)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    child: Text(
                      value,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                if (description != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    description!,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _colorFor(_StatusTone tone) {
    return switch (tone) {
      _StatusTone.success => PromptTraceColors.riskLow,
      _StatusTone.warning => PromptTraceColors.warning,
      _StatusTone.error => PromptTraceColors.error,
    };
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Divider(height: 1, color: PromptTraceColors.borderDefault),
    );
  }
}

enum _StatusTone { success, warning, error }
