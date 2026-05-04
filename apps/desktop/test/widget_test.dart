import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_trace_desktop/app.dart';

void main() {
  testWidgets('renders the desktop session workspace shell', (tester) async {
    await tester.pumpWidget(const PromptTraceApp());

    expect(find.text('PromptTrace'), findsOneWidget);
    expect(find.text('Sessions'), findsWidgets);
    expect(find.text('Reviews'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('No sessions yet.'), findsOneWidget);
    expect(
      find.text('Install the Claude Code hook, then run a prompt.'),
      findsOneWidget,
    );
    expect(find.text('Prompt'), findsOneWidget);
    expect(find.text('Result'), findsOneWidget);
    expect(find.text('AI Review'), findsOneWidget);
  });

  testWidgets('creates the project database on first launch', (tester) async {
    final tempDir = Directory.systemTemp.createTempSync(
      'prompttrace_first_launch_',
    );
    addTearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });
    final databasePath = '${tempDir.path}/.prompttrace/prompttrace.sqlite';

    await tester.pumpWidget(
      PromptTraceApp(
        databasePath: databasePath,
        promptTraceRootPath: tempDir.path,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No sessions yet.'), findsOneWidget);
    expect(File(databasePath).existsSync(), isTrue);
  });
}
