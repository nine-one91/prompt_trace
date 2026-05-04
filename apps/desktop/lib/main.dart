import 'package:flutter/widgets.dart';

import 'app.dart';

void main() {
  const databasePath = String.fromEnvironment('PROMPTTRACE_DB');

  runApp(
    PromptTraceApp(databasePath: databasePath.isEmpty ? null : databasePath),
  );
}
