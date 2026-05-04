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
}
