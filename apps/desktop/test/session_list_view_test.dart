import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_desktop/features/sessions/session_list_view.dart';
import 'package:prompt_trace_desktop/theme/prompt_trace_theme.dart';

void main() {
  testWidgets('session row displays the scan-critical session fields', (
    tester,
  ) async {
    await tester.pumpWidget(
      _testApp(
        SessionListView(
          records: [_record()],
          selectedSessionId: 'session-1',
          onSelect: (_) {},
        ),
      ),
    );

    expect(find.text('10:05'), findsOneWidget);
    expect(find.text('claude-code / sonnet'), findsOneWidget);
    expect(
      find.text('Render the dense desktop session list from SQLite records'),
      findsOneWidget,
    );
    expect(find.text('2 files'), findsOneWidget);
    expect(find.text('2m 03s'), findsOneWidget);
    expect(find.text('medium'), findsOneWidget);
    expect(find.text('completed'), findsOneWidget);
    expect(find.text('High confidence'), findsOneWidget);
  });

  testWidgets('hover, focus, and selected states keep row height stable', (
    tester,
  ) async {
    const rowKey = ValueKey('session-row-session-1');

    await tester.pumpWidget(
      _testApp(SessionListView(records: [_record()], onSelect: (_) {})),
    );

    final defaultHeight = tester.getSize(find.byKey(rowKey)).height;
    expect(defaultHeight, 44);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: tester.getCenter(find.byKey(rowKey)));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(rowKey)).height, defaultHeight);

    await tester.tap(find.byKey(rowKey));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(rowKey)).height, defaultHeight);

    await tester.pumpWidget(
      _testApp(
        SessionListView(
          records: [_record()],
          selectedSessionId: 'session-1',
          onSelect: (_) {},
        ),
      ),
    );
    expect(tester.getSize(find.byKey(rowKey)).height, defaultHeight);
  });

  testWidgets('scrollbar stays attached while hovered', (tester) async {
    await tester.pumpWidget(
      _testApp(SessionListView(records: _records(16), onSelect: (_) {})),
    );

    final scrollbar = tester.widget<Scrollbar>(_explicitScrollbarFinder());
    expect(scrollbar.controller, isNotNull);
    expect(scrollbar.controller!.hasClients, isTrue);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    final scrollbarBounds = tester.getRect(_explicitScrollbarFinder());
    await gesture.addPointer(location: const Offset(-20, -20));
    await gesture.moveTo(scrollbarBounds.bottomCenter + const Offset(0, -2));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('dirty baseline displays low confidence text', (tester) async {
    await tester.pumpWidget(
      _testApp(
        SessionListView(
          records: [_record(baselineDirty: true, reliability: Reliability.low)],
        ),
      ),
    );

    expect(find.textContaining('Low confidence'), findsOneWidget);
  });

  testWidgets('session row formats UTC start time in the local timezone', (
    tester,
  ) async {
    final startedAt = DateTime.utc(2026, 5, 4, 1, 5);
    final expectedTime = _clockLabel(startedAt.toLocal());
    final utcTime = _clockLabel(startedAt.toUtc());

    await tester.pumpWidget(
      _testApp(SessionListView(records: [_record(startedAt: startedAt)])),
    );

    expect(find.text(expectedTime), findsOneWidget);
    if (expectedTime != utcTime) {
      expect(find.text(utcTime), findsNothing);
    }
  });

  testWidgets('empty state remains available when there are no rows', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(const SessionListView(records: [])));

    expect(find.text('No sessions yet.'), findsOneWidget);
    expect(
      find.text('Install the Claude Code hook, then run a prompt.'),
      findsOneWidget,
    );
  });
}

Finder _explicitScrollbarFinder() {
  return find.byWidgetPredicate(
    (widget) => widget is Scrollbar && widget.child is SingleChildScrollView,
  );
}

Widget _testApp(Widget child) {
  return MaterialApp(
    theme: buildPromptTraceTheme().copyWith(platform: TargetPlatform.macOS),
    home: Scaffold(body: SizedBox(width: 640, height: 360, child: child)),
  );
}

SessionRecord _record({
  bool baselineDirty = false,
  Reliability reliability = Reliability.high,
  DateTime? startedAt,
}) {
  return _recordWithId(
    'session-1',
    baselineDirty: baselineDirty,
    reliability: reliability,
    startedAt: startedAt,
  );
}

List<SessionRecord> _records(int count) {
  return [
    for (var index = 0; index < count; index += 1)
      _recordWithId('session-$index'),
  ];
}

SessionRecord _recordWithId(
  String sessionId, {
  bool baselineDirty = false,
  Reliability reliability = Reliability.high,
  DateTime? startedAt,
}) {
  return SessionRecord(
    session: Session(
      id: sessionId,
      provider: 'claude-code',
      model: 'sonnet',
      prompt: 'Render the dense desktop session list from SQLite records',
      repoPath: '/workspace/prompt_trace',
      branch: 'main',
      startedAt: startedAt ?? DateTime(2026, 5, 4, 10, 5),
      endedAt: DateTime(2026, 5, 4, 10, 7, 3),
      latencyMs: 123000,
      status: SessionStatus.completed,
      baselineCommit: 'abc123',
      baselineStatus: baselineDirty ? ' M lib/app.dart' : '',
      baselineDirty: baselineDirty,
    ),
    result: SessionResult(
      id: 'result-1',
      sessionId: sessionId,
      finalStatus: ' M lib/app.dart',
      gitDiff: 'diff --git a/lib/app.dart b/lib/app.dart',
      changedFiles: const ['lib/app.dart', 'test/app_test.dart'],
      untrackedFiles: const [],
      fileStats: const FileStats(added: 1, modified: 1, deleted: 0),
      capturedCommands: const [],
      reliability: reliability,
      createdAt: DateTime(2026, 5, 4, 10, 7, 4),
    ),
    review: Review.completed(
      id: 'review-1',
      sessionId: sessionId,
      requirementScore: 82,
      riskLevel: RiskLevel.medium,
      summary: 'Looks reasonable.',
      createdAt: DateTime(2026, 5, 4, 10, 7, 5),
    ),
  );
}

String _clockLabel(DateTime value) {
  return '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';
}
