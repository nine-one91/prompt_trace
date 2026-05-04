import 'package:flutter/material.dart';

import 'shell/prompt_trace_shell.dart';
import 'theme/prompt_trace_theme.dart';

class PromptTraceApp extends StatelessWidget {
  const PromptTraceApp({super.key, this.databasePath});

  final String? databasePath;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PromptTrace',
      theme: buildPromptTraceTheme(),
      home: PromptTraceShell(databasePath: databasePath),
    );
  }
}
