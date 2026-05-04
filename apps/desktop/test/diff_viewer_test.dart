import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_trace_desktop/features/sessions/diff_viewer.dart';
import 'package:prompt_trace_desktop/theme/prompt_trace_theme.dart';

void main() {
  testWidgets('diff viewer distinguishes added and removed lines', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(const DiffViewer(diffText: _diff)));

    expect(find.text('apps/desktop/lib/main.dart'), findsOneWidget);
    expect(
      find.text('+void main() => runApp(const PromptTraceApp());'),
      findsOneWidget,
    );
    expect(find.text('-void main() {}'), findsOneWidget);

    final added = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('diff-line-added-2')),
    );
    final removed = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('diff-line-removed-2')),
    );

    expect(
      (added.decoration as BoxDecoration).color,
      PromptTraceColors.diffAddedBg,
    );
    expect(
      (removed.decoration as BoxDecoration).color,
      PromptTraceColors.diffRemovedBg,
    );
  });

  testWidgets(
    'diff viewer shows untracked files and large diff omitted state',
    (tester) async {
      await tester.pumpWidget(
        _testApp(
          const DiffViewer(
            diffText: _diff,
            untrackedFiles: [
              'apps/desktop/lib/features/review/review_panel.dart',
            ],
            maxRenderableLines: 4,
          ),
        ),
      );

      expect(find.text('Untracked Files'), findsOneWidget);
      expect(
        find.text('apps/desktop/lib/features/review/review_panel.dart'),
        findsOneWidget,
      );
      expect(find.text('Large diff omitted.'), findsOneWidget);
    },
  );

  testWidgets('scrollbar stays attached while hovered', (tester) async {
    await tester.pumpWidget(_testApp(DiffViewer(diffText: _longDiff())));

    final scrollbar = tester.widget<Scrollbar>(_explicitScrollbarFinder());
    expect(scrollbar.controller, isNotNull);
    expect(scrollbar.controller!.hasClients, isTrue);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    final scrollbarBounds = tester.getRect(_explicitScrollbarFinder());
    await gesture.addPointer(location: const Offset(-20, -20));
    await gesture.moveTo(scrollbarBounds.centerRight + const Offset(-2, 0));
    await tester.pump();

    expect(tester.takeException(), isNull);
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
    home: Scaffold(body: SizedBox(width: 720, height: 420, child: child)),
  );
}

const _diff = '''
diff --git a/apps/desktop/lib/main.dart b/apps/desktop/lib/main.dart
@@ -1,3 +1,3 @@
 import 'package:flutter/material.dart';
-void main() {}
+void main() => runApp(const PromptTraceApp());
''';

String _longDiff() {
  final lines = StringBuffer('''
diff --git a/apps/desktop/lib/main.dart b/apps/desktop/lib/main.dart
@@ -1,1 +1,80 @@
''');
  for (var index = 0; index < 80; index += 1) {
    lines.writeln('+line $index');
  }
  return lines.toString();
}
