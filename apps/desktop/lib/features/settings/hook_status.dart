enum ClaudeHookState { installed, notInstalled, cliMissing, mismatched }

final class HookStatus {
  const HookStatus({
    required this.claudeHookState,
    required this.hookCliPath,
    required this.sqliteDbPath,
    required this.claudeSettingsPath,
    this.configuredHookCommand,
    this.reviewEngineName = 'Rule-based diff review',
    this.externalLlmEnabled = false,
  });

  factory HookStatus.defaults() {
    return const HookStatus(
      claudeHookState: ClaudeHookState.notInstalled,
      hookCliPath: 'packages/hook_cli/bin/prompttrace.dart',
      sqliteDbPath: 'prompttrace.sqlite',
      claudeSettingsPath: '~/.claude/settings.json',
    );
  }

  final ClaudeHookState claudeHookState;
  final String hookCliPath;
  final String sqliteDbPath;
  final String claudeSettingsPath;
  final String? configuredHookCommand;
  final String reviewEngineName;
  final bool externalLlmEnabled;

  bool get claudeHookInstalled => claudeHookState == ClaudeHookState.installed;

  String get hookStateLabel {
    return switch (claudeHookState) {
      ClaudeHookState.installed => 'Installed',
      ClaudeHookState.notInstalled => 'Not installed',
      ClaudeHookState.cliMissing => 'CLI missing',
      ClaudeHookState.mismatched => 'Mismatched',
    };
  }

  String get hookStateDescription {
    return switch (claudeHookState) {
      ClaudeHookState.installed =>
        'Claude Code hook points to the configured PromptTrace Hook CLI.',
      ClaudeHookState.notInstalled => 'Claude Code hook is not installed.',
      ClaudeHookState.cliMissing =>
        'Configured PromptTrace Hook CLI path does not exist.',
      ClaudeHookState.mismatched =>
        'Claude Code hook points to a different CLI command.',
    };
  }

  String get externalLlmLabel => externalLlmEnabled ? 'Enabled' : 'Disabled';
}
