import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_desktop/features/sessions/session_detail_view.dart';
import 'package:prompt_trace_desktop/theme/prompt_trace_theme.dart';

void main() {
  testWidgets(
    'detail view shows prompt, result, metadata, review, and suggestions',
    (tester) async {
      await tester.pumpWidget(_testApp(SessionDetailView(record: _record())));

      expect(find.text('Original Prompt'), findsWidgets);
      expect(find.text(_prompt), findsNWidgets(2));
      expect(find.text('Claude Response'), findsOneWidget);
      expect(find.text(_responseText), findsOneWidget);
      expect(find.text('Changed Files'), findsOneWidget);
      expect(
        find.text('apps/desktop/lib/features/sessions/diff_viewer.dart'),
        findsWidgets,
      );
      expect(find.text('Untracked Files'), findsWidgets);
      expect(
        find.text('apps/desktop/lib/features/review/review_panel.dart'),
        findsWidgets,
      );
      expect(find.text('Metadata'), findsOneWidget);
      expect(find.text('sonnet'), findsOneWidget);
      expect(find.text('2m 03s'), findsOneWidget);
      expect(find.text('task-10-session-detail-ui'), findsOneWidget);
      expect(find.text('Clean baseline'), findsOneWidget);
      expect(find.text('2 changed files'), findsOneWidget);
      expect(find.text('High confidence'), findsOneWidget);
      expect(find.text('Input Tokens'), findsOneWidget);
      expect(find.text('128'), findsOneWidget);
      expect(find.text('Output Tokens'), findsOneWidget);
      expect(find.text('64'), findsOneWidget);
      expect(find.text('AI Review'), findsOneWidget);
      expect(find.text('88/100'), findsOneWidget);
      expect(find.text('high'), findsWidgets);
      expect(find.text('Missing test coverage'), findsOneWidget);
      expect(
        find.text('Add widget coverage for failed reviews.'),
        findsOneWidget,
      );
      expect(find.text('Prompt Suggestions'), findsOneWidget);
      expect(find.text(_suggestion), findsOneWidget);
    },
  );

  testWidgets(
    'review failed state keeps prompt and diff visible with failure message',
    (tester) async {
      await tester.pumpWidget(
        _testApp(
          SessionDetailView(
            record: _record(
              review: Review.failed(
                id: 'session-1-review',
                sessionId: 'session-1',
                errorMessage: 'review timed out',
                createdAt: DateTime(2026, 5, 4, 10, 8),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Review failed.'), findsOneWidget);
      expect(find.text('Prompt and diff are still available.'), findsOneWidget);
      expect(find.text('review timed out'), findsOneWidget);
      expect(find.text(_prompt), findsOneWidget);
      expect(
        find.text('+class DiffViewer extends StatelessWidget {'),
        findsOneWidget,
      );
    },
  );

  testWidgets('narrow detail view switches sections with tabs', (tester) async {
    await tester.pumpWidget(
      _testApp(SessionDetailView(record: _record()), width: 560, height: 620),
    );

    expect(find.text('Original Prompt'), findsOneWidget);

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();

    expect(find.text('AI Review'), findsOneWidget);
    expect(find.text('Missing test coverage'), findsOneWidget);
  });
}

Widget _testApp(Widget child, {double width = 1100, double height = 820}) {
  return MaterialApp(
    theme: buildPromptTraceTheme(),
    home: Scaffold(
      body: SizedBox(width: width, height: height, child: child),
    ),
  );
}

SessionRecord _record({Review? review}) {
  const sessionId = 'session-1';
  return SessionRecord(
    session: Session(
      id: sessionId,
      provider: 'claude-code',
      model: 'sonnet',
      prompt: _prompt,
      repoPath: '/workspace/prompt_trace',
      branch: 'task-10-session-detail-ui',
      startedAt: DateTime(2026, 5, 4, 10, 5),
      endedAt: DateTime(2026, 5, 4, 10, 7, 3),
      latencyMs: 123000,
      status: SessionStatus.completed,
      baselineCommit: 'abc123',
      baselineStatus: '',
      baselineDirty: false,
    ),
    result: SessionResult(
      id: 'session-1-result',
      sessionId: sessionId,
      finalStatus: ' M apps/desktop/lib/features/sessions/diff_viewer.dart',
      gitDiff: _diff,
      responseText: _responseText,
      tokenUsage: const TokenUsage(inputTokens: 128, outputTokens: 64),
      changedFiles: const [
        'apps/desktop/lib/features/sessions/diff_viewer.dart',
      ],
      untrackedFiles: const [
        'apps/desktop/lib/features/review/review_panel.dart',
      ],
      fileStats: const FileStats(added: 1, modified: 1, deleted: 0),
      capturedCommands: const [],
      reliability: Reliability.high,
      createdAt: DateTime(2026, 5, 4, 10, 7, 4),
    ),
    review: review ?? _completedReview(sessionId),
  );
}

Review _completedReview(String sessionId) {
  return Review.completed(
    id: 'session-1-review',
    sessionId: sessionId,
    requirementScore: 88,
    riskLevel: RiskLevel.high,
    summary: 'Detail UI covers prompt, diff, and review panels.',
    findings: const [
      ReviewFinding(
        title: 'Missing test coverage',
        severity: RiskLevel.high,
        filePath: 'apps/desktop/lib/features/sessions/session_detail_view.dart',
        lineNumber: 42,
        description: 'The detail panel needs widget coverage.',
        recommendation: 'Add widget coverage for failed reviews.',
      ),
    ],
    missingTests: const ['Failed review detail state'],
    promptSuggestions: const [_suggestion],
    createdAt: DateTime(2026, 5, 4, 10, 8),
    reviewer: 'rule-based',
  );
}

const _prompt =
    'Render the full PromptTrace session detail screen with prompt, diff, review, and suggestions.';

const _suggestion =
    'Render the PromptTrace session detail screen and verify prompt, diff, review, and suggestions widget states.';

const _responseText =
    'Implemented the session detail screen and added focused widget coverage.';

const _diff = '''
diff --git a/apps/desktop/lib/features/sessions/diff_viewer.dart b/apps/desktop/lib/features/sessions/diff_viewer.dart
@@ -1,3 +1,4 @@
 import 'package:flutter/material.dart';
-class OldDiffViewer {}
+class DiffViewer extends StatelessWidget {
+  const DiffViewer({super.key});
+}
''';
