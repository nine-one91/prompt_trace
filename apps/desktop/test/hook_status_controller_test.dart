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

  test('derives PromptTrace-owned storage paths from project root', () {
    final controller = HookStatusController.forPromptTraceProject(
      promptTraceRootPath: tempDir.path,
      claudeSettingsPath: _settingsPath(tempDir),
    );

    expect(
      controller.hookCliPath,
      '${tempDir.path}/packages/hook_cli/bin/prompttrace.dart',
    );
    expect(
      controller.sqliteDbPath,
      '${tempDir.path}/.prompttrace/prompttrace.sqlite',
    );
  });

  test('infers PromptTrace project root from nested app launch paths', () {
    File('${tempDir.path}/pubspec.yaml').writeAsStringSync('name: test');
    Directory('${tempDir.path}/packages/hook_cli').createSync(recursive: true);
    final nestedLaunchDirectory = Directory(
      '${tempDir.path}/apps/desktop/build/macos/Build/Products/Debug/'
      'prompt_trace_desktop.app/Contents/MacOS',
    )..createSync(recursive: true);

    expect(
      HookStatusController.inferPromptTraceRootPath(
        fromPath: nestedLaunchDirectory.path,
      ),
      tempDir.path,
    );
  });

  test('uses a selected Claude settings file as-is', () {
    final settingsFile = File('${tempDir.path}/settings.local.json')
      ..createSync();

    expect(
      HookStatusController.claudeSettingsPathForSelection(settingsFile.path),
      settingsFile.path,
    );
  });

  test('resolves a selected .claude folder to settings.local.json', () {
    final claudeDirectory = Directory('${tempDir.path}/.claude')..createSync();

    expect(
      HookStatusController.claudeSettingsPathForSelection(
        '${claudeDirectory.path}/',
      ),
      '${claudeDirectory.path}/settings.local.json',
    );
  });

  test('resolves a selected project folder to local Claude settings', () {
    final projectDirectory = Directory('${tempDir.path}/target_repo')
      ..createSync();

    expect(
      HookStatusController.claudeSettingsPathForSelection(
        projectDirectory.path,
      ),
      '${projectDirectory.path}/.claude/settings.local.json',
    );
  });

  test(
    'installs project Claude hooks that write to PromptTrace storage',
    () async {
      final promptTraceRoot = Directory('${tempDir.path}/prompt_trace')
        ..createSync();
      final cliPath =
          '${promptTraceRoot.path}/packages/hook_cli/bin/prompttrace.dart';
      File(cliPath)
        ..createSync(recursive: true)
        ..writeAsStringSync('void main() {}');
      final targetProject = Directory('${tempDir.path}/target_repo')
        ..createSync();
      final settingsPath = '${targetProject.path}/.claude/settings.local.json';

      final status = await HookStatusController.forPromptTraceProject(
        promptTraceRootPath: promptTraceRoot.path,
        claudeSettingsPath: settingsPath,
      ).install();

      final startScript = File(
        '${targetProject.path}/.claude/hooks/prompttrace-start.sh',
      );
      final endScript = File(
        '${targetProject.path}/.claude/hooks/prompttrace-end.sh',
      );
      final settingsText = File(settingsPath).readAsStringSync();
      final startScriptText = startScript.readAsStringSync();
      final endScriptText = endScript.readAsStringSync();

      expect(status.claudeHookState, ClaudeHookState.installed);
      expect(File(settingsPath).existsSync(), isTrue);
      expect(startScript.existsSync(), isTrue);
      expect(endScript.existsSync(), isTrue);
      expect(settingsText, contains('UserPromptSubmit'));
      expect(settingsText, contains('Stop'));
      expect(settingsText, contains('prompttrace-start.sh'));
      expect(settingsText, contains('prompttrace-end.sh'));
      expect(
        startScriptText,
        contains('CLI_DIR="${promptTraceRoot.path}/packages/hook_cli"'),
      );
      expect(
        startScriptText,
        contains(
          'DB="${promptTraceRoot.path}/.prompttrace/prompttrace.sqlite"',
        ),
      );
      expect(
        startScriptText,
        contains(r'git -C "$REPO" rev-parse --verify HEAD'),
      );
      expect(endScriptText, contains('record --event end'));
      expect(
        Directory('${promptTraceRoot.path}/.prompttrace').existsSync(),
        isTrue,
      );
    },
  );
}

String _writeCli(Directory tempDir) {
  final cliPath = '${tempDir.path}/prompttrace';
  File(cliPath).writeAsStringSync('prompttrace cli');
  return cliPath;
}

String _settingsPath(Directory tempDir) {
  return '${tempDir.path}/.claude/settings.json';
}
