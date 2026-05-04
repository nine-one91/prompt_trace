import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_trace_desktop/features/settings/hook_status.dart';
import 'package:prompt_trace_desktop/features/settings/hook_status_controller.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('prompttrace_hook_status_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test(
    'detects installed Claude Code hook pointing at configured CLI',
    () async {
      final cliPath = _writeCli(tempDir);
      final settingsPath = _settingsPath(tempDir);
      final dbPath = '${tempDir.path}/prompttrace.sqlite';
      File(settingsPath)
        ..createSync(recursive: true)
        ..writeAsStringSync('''
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "$cliPath record --event end --db $dbPath --repo /repo"
          }
        ]
      }
    ]
  }
}
''');

      final status = await HookStatusController(
        hookCliPath: cliPath,
        sqliteDbPath: dbPath,
        claudeSettingsPath: settingsPath,
      ).check();

      expect(status.claudeHookState, ClaudeHookState.installed);
      expect(status.claudeHookInstalled, isTrue);
      expect(status.configuredHookCommand, contains(cliPath));
      expect(status.hookCliPath, cliPath);
      expect(status.sqliteDbPath, dbPath);
      expect(status.externalLlmEnabled, isFalse);
    },
  );

  test(
    'reports missing Claude hook without installing or writing files',
    () async {
      final cliPath = _writeCli(tempDir);
      final settingsPath = _settingsPath(tempDir);

      final status = await HookStatusController(
        hookCliPath: cliPath,
        sqliteDbPath: '${tempDir.path}/prompttrace.sqlite',
        claudeSettingsPath: settingsPath,
      ).check();

      expect(status.claudeHookState, ClaudeHookState.notInstalled);
      expect(status.claudeHookInstalled, isFalse);
      expect(File(settingsPath).existsSync(), isFalse);
    },
  );

  test('reports hook mismatch when Claude points to a different CLI', () async {
    final cliPath = _writeCli(tempDir);
    final otherCliPath = '${tempDir.path}/other-prompttrace';
    File(otherCliPath).writeAsStringSync('other cli');
    final settingsPath = _settingsPath(tempDir);
    File(settingsPath)
      ..createSync(recursive: true)
      ..writeAsStringSync('''
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "$otherCliPath record --event end"
          }
        ]
      }
    ]
  }
}
''');

    final status = await HookStatusController(
      hookCliPath: cliPath,
      sqliteDbPath: '${tempDir.path}/prompttrace.sqlite',
      claudeSettingsPath: settingsPath,
    ).check();

    expect(status.claudeHookState, ClaudeHookState.mismatched);
    expect(status.claudeHookInstalled, isFalse);
    expect(status.configuredHookCommand, contains(otherCliPath));
  });
}

String _writeCli(Directory tempDir) {
  final cliPath = '${tempDir.path}/prompttrace';
  File(cliPath).writeAsStringSync('prompttrace cli');
  return cliPath;
}

String _settingsPath(Directory tempDir) {
  return '${tempDir.path}/.claude/settings.json';
}
