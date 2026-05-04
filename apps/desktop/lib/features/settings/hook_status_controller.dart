import 'dart:convert';
import 'dart:io';

import 'hook_status.dart';

final class HookStatusController {
  const HookStatusController({
    required this.hookCliPath,
    required this.sqliteDbPath,
    required this.claudeSettingsPath,
    this.reviewEngineName = 'Rule-based diff review',
    this.externalLlmEnabled = false,
  });

  final String hookCliPath;
  final String sqliteDbPath;
  final String claudeSettingsPath;
  final String reviewEngineName;
  final bool externalLlmEnabled;

  Future<HookStatus> check() async {
    final cliExists = await File(hookCliPath).exists();
    final configuredHookCommand = await _configuredHookCommand();

    final state = _stateFor(
      cliExists: cliExists,
      configuredHookCommand: configuredHookCommand,
    );

    return HookStatus(
      claudeHookState: state,
      hookCliPath: hookCliPath,
      sqliteDbPath: sqliteDbPath,
      claudeSettingsPath: claudeSettingsPath,
      configuredHookCommand: configuredHookCommand,
      reviewEngineName: reviewEngineName,
      externalLlmEnabled: externalLlmEnabled,
    );
  }

  ClaudeHookState _stateFor({
    required bool cliExists,
    required String? configuredHookCommand,
  }) {
    if (!cliExists) {
      return ClaudeHookState.cliMissing;
    }

    if (configuredHookCommand == null) {
      return ClaudeHookState.notInstalled;
    }

    if (configuredHookCommand.contains(hookCliPath)) {
      return ClaudeHookState.installed;
    }

    return ClaudeHookState.mismatched;
  }

  Future<String?> _configuredHookCommand() async {
    final file = File(claudeSettingsPath);
    if (!await file.exists()) {
      return null;
    }

    final text = await file.readAsString();
    final strings = _stringsFromSettings(text);
    return _firstCommandPointingToHookCli(strings) ??
        _firstPromptTraceCommand(strings);
  }

  String? _firstCommandPointingToHookCli(Iterable<String> strings) {
    for (final value in strings) {
      if (value.contains(hookCliPath)) {
        return value;
      }
    }

    return null;
  }

  String? _firstPromptTraceCommand(Iterable<String> strings) {
    for (final value in strings) {
      final lower = value.toLowerCase();
      if (lower.contains('prompttrace') ||
          lower.contains('prompt_trace') ||
          lower.contains('prompt-trace')) {
        return value;
      }
    }

    return null;
  }

  Iterable<String> _stringsFromSettings(String text) {
    try {
      final decoded = jsonDecode(text);
      return _collectStrings(decoded);
    } on FormatException {
      return <String>[text];
    }
  }

  Iterable<String> _collectStrings(Object? value) sync* {
    switch (value) {
      case String():
        yield value;
      case List<Object?>():
        for (final item in value) {
          yield* _collectStrings(item);
        }
      case Map<Object?, Object?>():
        for (final item in value.values) {
          yield* _collectStrings(item);
        }
    }
  }
}
