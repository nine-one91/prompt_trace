import 'package:flutter/material.dart';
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
        ),
      ),
    );

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Claude Code Hook'), findsOneWidget);
    expect(find.text('Not installed'), findsOneWidget);
    expect(find.text('Hook CLI path'), findsOneWidget);
    expect(find.text('/usr/local/bin/prompttrace'), findsOneWidget);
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

  testWidgets('shell can navigate to settings', (tester) async {
    await tester.pumpWidget(const PromptTraceApp());

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Hook CLI path'), findsOneWidget);
    expect(find.text('SQLite DB path'), findsOneWidget);
  });
}

Widget _testApp(Widget child) {
  return MaterialApp(
    theme: buildPromptTraceTheme(),
    home: Scaffold(body: SizedBox(width: 920, height: 720, child: child)),
  );
}
