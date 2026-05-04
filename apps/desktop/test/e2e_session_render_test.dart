import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_desktop/app.dart';
import 'package:prompt_trace_storage/storage.dart';

void main() {
  testWidgets(
    'desktop app renders stored session list and detail from SQLite',
    (tester) async {
      final tempDir = Directory.systemTemp.createTempSync(
        'prompttrace_app_e2e_',
      );
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final dbPath = '${tempDir.path}/prompttrace.sqlite';
      await _seedDatabase(dbPath);

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1800, 1100);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(PromptTraceApp(databasePath: dbPath));
      await tester.pumpAndSettle();

      expect(find.text('claude-code / sonnet'), findsOneWidget);
      expect(find.text('Render seeded session from SQLite'), findsWidgets);
      expect(find.text('1 file'), findsOneWidget);
      expect(find.text('High confidence'), findsWidgets);
      expect(find.text('Original Prompt'), findsWidgets);
      expect(find.text('lib/app.dart'), findsWidgets);
      expect(find.text('+final ready = true;'), findsOneWidget);
      expect(find.text('Seeded review summary.'), findsOneWidget);
      expect(
        find.text('Make the acceptance criteria explicit.'),
        findsOneWidget,
      );
    },
  );
}

Future<void> _seedDatabase(String dbPath) async {
  final database = PromptTraceDatabase.open(dbPath);
  final repository = SqliteSessionRepository(database);

  try {
    const sessionId = 'seeded-session';
    await repository.saveSession(
      Session(
        id: sessionId,
        provider: 'claude-code',
        model: 'sonnet',
        prompt: 'Render seeded session from SQLite',
        repoPath: '/workspace/prompt_trace',
        branch: 'main',
        startedAt: DateTime(2026, 5, 4, 14),
        endedAt: DateTime(2026, 5, 4, 14, 1),
        latencyMs: 60000,
        status: SessionStatus.completed,
        baselineCommit: 'abc123',
        baselineStatus: '',
        baselineDirty: false,
      ),
    );
    await repository.saveResult(
      SessionResult(
        id: 'seeded-result',
        sessionId: sessionId,
        finalStatus: ' M lib/app.dart',
        gitDiff: '''
diff --git a/lib/app.dart b/lib/app.dart
@@ -1,2 +1,3 @@
 import 'package:flutter/material.dart';
+final ready = true;
''',
        changedFiles: const ['lib/app.dart'],
        untrackedFiles: const [],
        fileStats: const FileStats(added: 0, modified: 1, deleted: 0),
        capturedCommands: const [],
        reliability: Reliability.high,
        createdAt: DateTime(2026, 5, 4, 14, 1, 1),
      ),
    );
    await repository.saveReview(
      Review.completed(
        id: 'seeded-review',
        sessionId: sessionId,
        requirementScore: 91,
        riskLevel: RiskLevel.low,
        summary: 'Seeded review summary.',
        promptSuggestions: const ['Make the acceptance criteria explicit.'],
        createdAt: DateTime(2026, 5, 4, 14, 1, 2),
        reviewer: 'rule-based',
      ),
    );
  } finally {
    database.close();
  }
}
