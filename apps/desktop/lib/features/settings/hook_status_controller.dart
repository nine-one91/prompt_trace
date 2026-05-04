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

  factory HookStatusController.forPromptTraceProject({
    required String promptTraceRootPath,
    String? claudeSettingsPath,
    String reviewEngineName = 'Rule-based diff review',
    bool externalLlmEnabled = false,
  }) {
    final root = _withoutTrailingSlash(promptTraceRootPath);

    return HookStatusController(
      hookCliPath: '$root/packages/hook_cli/bin/prompttrace.dart',
      sqliteDbPath: '$root/.prompttrace/prompttrace.sqlite',
      claudeSettingsPath:
          claudeSettingsPath ?? '$root/.claude/settings.local.json',
      reviewEngineName: reviewEngineName,
      externalLlmEnabled: externalLlmEnabled,
    );
  }

  static String inferPromptTraceRootPath({String? fromPath}) {
    var directory = Directory(fromPath ?? Directory.current.path);

    for (var depth = 0; depth < 16; depth += 1) {
      if (File('${directory.path}/pubspec.yaml').existsSync() &&
          Directory('${directory.path}/packages/hook_cli').existsSync()) {
        return directory.path;
      }

      final parent = directory.parent;
      if (parent.path == directory.path) {
        break;
      }
      directory = parent;
    }

    return Directory(fromPath ?? Directory.current.path).path;
  }

  static String claudeSettingsPathForSelection(String selectedPath) {
    final normalized = _withoutTrailingSlash(selectedPath);
    final entityType = FileSystemEntity.typeSync(normalized);

    if (entityType == FileSystemEntityType.file) {
      return normalized;
    }

    if (_lastPathSegment(normalized) == '.claude') {
      return '$normalized/settings.local.json';
    }

    return '$normalized/.claude/settings.local.json';
  }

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

  Future<HookStatus> install() async {
    final promptTraceStorageDirectory = File(sqliteDbPath).parent;
    await promptTraceStorageDirectory.create(recursive: true);

    final hookDirectory = Directory(_hookDirectoryPath);
    await hookDirectory.create(recursive: true);

    final startScript = File(_startScriptPath);
    final endScript = File(_endScriptPath);
    await startScript.writeAsString(_hookScript(event: 'start'));
    await endScript.writeAsString(_hookScript(event: 'end'));
    await Process.run('chmod', ['+x', startScript.path]);
    await Process.run('chmod', ['+x', endScript.path]);

    final settingsFile = File(claudeSettingsPath);
    await settingsFile.parent.create(recursive: true);
    await settingsFile.writeAsString(
      const JsonEncoder.withIndent(
        '  ',
      ).convert(await _settingsWithPromptTraceHooks(settingsFile)),
    );

    return check();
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

    if (configuredHookCommand.contains(hookCliPath) ||
        configuredHookCommand.contains(_startScriptPath) ||
        configuredHookCommand.contains(_endScriptPath)) {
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
        _firstCommandPointingToGeneratedHook(strings) ??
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

  String? _firstCommandPointingToGeneratedHook(Iterable<String> strings) {
    for (final value in strings) {
      if (value.contains(_startScriptPath) || value.contains(_endScriptPath)) {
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

  Future<Map<String, Object?>> _settingsWithPromptTraceHooks(
    File settingsFile,
  ) async {
    final settings = await _readSettings(settingsFile);
    final hooks = Map<String, Object?>.from(
      (settings['hooks'] as Map<Object?, Object?>?) ??
          const <String, Object?>{},
    );

    hooks['UserPromptSubmit'] = _eventHooksWithPromptTraceCommand(
      existing: hooks['UserPromptSubmit'],
      command: _scriptCommand(_startScriptPath),
    );
    hooks['Stop'] = _eventHooksWithPromptTraceCommand(
      existing: hooks['Stop'],
      command: _scriptCommand(_endScriptPath),
    );
    settings['hooks'] = hooks;

    return settings;
  }

  Future<Map<String, Object?>> _readSettings(File settingsFile) async {
    if (!await settingsFile.exists()) {
      return <String, Object?>{};
    }

    try {
      final decoded = jsonDecode(await settingsFile.readAsString());
      if (decoded is Map<String, Object?>) {
        return Map<String, Object?>.from(decoded);
      }
      if (decoded is Map<Object?, Object?>) {
        return Map<String, Object?>.from(decoded);
      }
    } on FormatException {
      return <String, Object?>{};
    }

    return <String, Object?>{};
  }

  List<Object?> _eventHooksWithPromptTraceCommand({
    required Object? existing,
    required String command,
  }) {
    final eventHooks = <Object?>[];
    if (existing is List<Object?>) {
      for (final item in existing) {
        final cleaned = _withoutPromptTraceHooks(item);
        if (cleaned != null) {
          eventHooks.add(cleaned);
        }
      }
    }

    eventHooks.add({
      'hooks': [
        {'type': 'command', 'command': command},
      ],
    });

    return eventHooks;
  }

  Object? _withoutPromptTraceHooks(Object? item) {
    if (item is! Map<Object?, Object?>) {
      return item;
    }

    final hooks = item['hooks'];
    if (hooks is! List<Object?>) {
      return item;
    }

    final keptHooks = <Object?>[];
    for (final hook in hooks) {
      if (hook is Map<Object?, Object?>) {
        final command = hook['command'];
        if (command is String && _isPromptTraceHookCommand(command)) {
          continue;
        }
      }
      keptHooks.add(hook);
    }

    if (keptHooks.isEmpty) {
      return null;
    }

    return {...item, 'hooks': keptHooks};
  }

  bool _isPromptTraceHookCommand(String command) {
    final lower = command.toLowerCase();
    return lower.contains('prompttrace-start.sh') ||
        lower.contains('prompttrace-end.sh') ||
        lower.contains('prompttrace.dart record') ||
        lower.contains('prompt_trace/packages/hook_cli');
  }

  String _hookScript({required String event}) {
    final eventLabel = event == 'start' ? 'start' : 'end';
    final cliDirectory = File(hookCliPath).parent.parent.path;
    final logPath = '${File(sqliteDbPath).parent.path}/hook.log';

    return '''
#!/usr/bin/env bash

LOG="${_escapeForDoubleQuotedShell(logPath)}"
DB="${_escapeForDoubleQuotedShell(sqliteDbPath)}"
CLI_DIR="${_escapeForDoubleQuotedShell(cliDirectory)}"
REPO="\${CLAUDE_PROJECT_DIR:-\$PWD}"

mkdir -p "\$(dirname "\$DB")"

{
  echo "---- PromptTrace $eventLabel \$(date '+%Y-%m-%dT%H:%M:%S%z') ----"
  echo "PWD=\$PWD"
  echo "CLAUDE_PROJECT_DIR=\${CLAUDE_PROJECT_DIR:-}"
  echo "REPO=\$REPO"
} >> "\$LOG" 2>&1

if ! git -C "\$REPO" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Skipping PromptTrace $eventLabel: \$REPO is not a Git repository." >> "\$LOG" 2>&1
  exit 0
fi

if ! git -C "\$REPO" rev-parse --verify HEAD >/dev/null 2>&1; then
  echo "Skipping PromptTrace $eventLabel: \$REPO has no HEAD commit." >> "\$LOG" 2>&1
  exit 0
fi

cd "\$CLI_DIR" || exit 0
dart run bin/prompttrace.dart record --event $event --db "\$DB" --repo "\$REPO" >> "\$LOG" 2>&1 || true

exit 0
''';
  }

  String _scriptCommand(String scriptPath) {
    return '"${_escapeForDoubleQuotedShell(scriptPath)}"';
  }

  String get _hookDirectoryPath {
    return '${File(claudeSettingsPath).parent.path}/hooks';
  }

  String get _startScriptPath => '$_hookDirectoryPath/prompttrace-start.sh';

  String get _endScriptPath => '$_hookDirectoryPath/prompttrace-end.sh';
}

String _withoutTrailingSlash(String value) {
  if (value.endsWith('/') && value.length > 1) {
    return value.substring(0, value.length - 1);
  }

  return value;
}

String _lastPathSegment(String value) {
  final parts = _withoutTrailingSlash(value).split(RegExp(r'[/\\]+'));
  return parts.isEmpty ? value : parts.last;
}

String _escapeForDoubleQuotedShell(String value) {
  return value
      .replaceAll(r'\', r'\\')
      .replaceAll(r'"', r'\"')
      .replaceAll(r'$', r'\$')
      .replaceAll('`', r'\`');
}
