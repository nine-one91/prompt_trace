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
}

Widget _testApp(Widget child) {
  return MaterialApp(
    theme: buildPromptTraceTheme(),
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
