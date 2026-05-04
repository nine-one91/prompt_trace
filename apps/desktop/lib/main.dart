import 'package:flutter/widgets.dart';

import 'app.dart';
import 'features/settings/hook_status_controller.dart';

void main() {
  const databasePath = String.fromEnvironment('PROMPTTRACE_DB');
  const promptTraceRootPath = String.fromEnvironment('PROMPTTRACE_ROOT');
  final inferredRootPath = promptTraceRootPath.isEmpty
      ? HookStatusController.inferPromptTraceRootPath()
      : promptTraceRootPath;
  final paths = HookStatusController.forPromptTraceProject(
    promptTraceRootPath: inferredRootPath,
  );

  runApp(
    PromptTraceApp(
      databasePath: databasePath.isEmpty ? paths.sqliteDbPath : databasePath,
      promptTraceRootPath: inferredRootPath,
    ),
  );
}
