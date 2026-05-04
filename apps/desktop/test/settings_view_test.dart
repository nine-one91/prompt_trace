import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_trace_desktop/app.dart';
import 'package:prompt_trace_desktop/features/settings/hook_status.dart';
import 'package:prompt_trace_desktop/features/settings/settings_view.dart';
import 'package:prompt_trace_desktop/theme/prompt_trace_theme.dart';

void main() {
  testWidgets('settings shows hook, storage, review, and API status', (
    tester,
  ) async {
    await tester.pumpWidget(
      _testApp(
        const SettingsView(
          status: HookStatus(
            claudeHookState: ClaudeHookState.notInstalled,
            hookCliPath: '/usr/local/bin/prompttrace',
            sqliteDbPath: '/Users/nain/.prompttrace/prompttrace.sqlite',
            claudeSettingsPath: '/Users/nain/.claude/settings.json',
            reviewEngineName: 'Rule-based diff review',
            externalLlmEnabled: false,
          ),
          onChooseClaudeSettingsTarget: null,
          onInstallHook: null,
        ),
      ),
    );

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Claude Code Hook'), findsOneWidget);
    expect(find.text('Not installed'), findsOneWidget);
    expect(find.text('Install Claude Code Hook'), findsOneWidget);
    expect(find.text('Choose Claude Project or Settings'), findsOneWidget);
    expect(find.text('Hook CLI path'), findsOneWidget);
    expect(find.text('/usr/local/bin/prompttrace'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('SQLite DB path'), findsOneWidget);
    expect(
      find.text('/Users/nain/.prompttrace/prompttrace.sqlite'),
      findsOneWidget,
    );
    expect(find.text('Review Engine'), findsOneWidget);
    expect(find.text('Rule-based diff review'), findsOneWidget);
    expect(find.text('External LLM API'), findsOneWidget);
    expect(find.text('Disabled'), findsOneWidget);
  });

  testWidgets('settings lets users choose Claude target and install hook', (
    tester,
  ) async {
    var chooseCount = 0;
    var installCount = 0;

    await tester.pumpWidget(
      _testApp(
        SettingsView(
          status: const HookStatus(
            claudeHookState: ClaudeHookState.notInstalled,
            hookCliPath: '/usr/local/bin/prompttrace',
            sqliteDbPath: '/prompt_trace/.prompttrace/prompttrace.sqlite',
            claudeSettingsPath: '/target/.claude/settings.local.json',
          ),
          onChooseClaudeSettingsTarget: () async {
            chooseCount += 1;
          },
          onInstallHook: () async {
            installCount += 1;
          },
        ),
      ),
    );

    await tester.tap(find.text('Choose Claude Project or Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Install Claude Code Hook'));
    await tester.pumpAndSettle();

    expect(chooseCount, 1);
    expect(installCount, 1);
  });

  testWidgets('shell can navigate to settings', (tester) async {
    await tester.pumpWidget(const PromptTraceApp());

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Hook CLI path'), findsOneWidget);
    expect(find.text('SQLite DB path'), findsOneWidget);
  });

  testWidgets(
    'shell persists Claude settings path across navigation and restart',
    (tester) async {
      final promptTraceRoot = Directory.systemTemp.createTempSync(
        'prompttrace_settings_root_',
      );
      final targetProject = Directory('${promptTraceRoot.path}/target_project')
        ..createSync();
      final databasePath = '${promptTraceRoot.path}/prompttrace.sqlite';
      final expectedSettingsPath =
          '${targetProject.path}/.claude/settings.local.json';
      const pickerChannel = MethodChannel('prompt_trace/settings_picker');

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pickerChannel, (call) async {
            expect(call.method, 'pickClaudeSettingsTarget');
            return targetProject.path;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(pickerChannel, null);
        if (promptTraceRoot.existsSync()) {
          promptTraceRoot.deleteSync(recursive: true);
        }
      });

      await tester.pumpWidget(
        PromptTraceApp(
          databasePath: databasePath,
          promptTraceRootPath: promptTraceRoot.path,
        ),
      );
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Choose Claude Project or Settings'));
      await tester.pumpAndSettle();

      final persistedSettings = File(
        '${promptTraceRoot.path}/.prompttrace/settings.json',
      );
      await _pumpUntil(tester, persistedSettings.existsSync);

      expect(find.text(expectedSettingsPath), findsOneWidget);
      expect(persistedSettings.existsSync(), isTrue);
      expect(
        persistedSettings.readAsStringSync(),
        contains(expectedSettingsPath),
      );

      await tester.tap(find.text('Sessions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text(expectedSettingsPath), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(
        PromptTraceApp(
          databasePath: databasePath,
          promptTraceRootPath: promptTraceRoot.path,
        ),
      );
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text(expectedSettingsPath), findsOneWidget);
    },
  );
}

Widget _testApp(Widget child) {
  return MaterialApp(
    theme: buildPromptTraceTheme(),
    home: Scaffold(body: SizedBox(width: 920, height: 720, child: child)),
  );
}

Future<void> _pumpUntil(WidgetTester tester, bool Function() condition) async {
  for (var attempt = 0; attempt < 20; attempt += 1) {
    if (condition()) {
      return;
    }
    await tester.pump(const Duration(milliseconds: 25));
  }
}
