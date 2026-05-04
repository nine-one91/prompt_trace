import 'dart:io';

import 'package:prompt_trace_hook_cli/commands/record_command.dart';
import 'package:prompt_trace_hook_cli/commands/usage.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.isEmpty || arguments.contains('--help')) {
    stdout.write(promptTraceUsage);
    return;
  }

  if (arguments.first == 'record') {
    final code = await const RecordCommand().run(
      arguments: arguments,
      stdin: stdin,
      stdout: stdout,
      stderr: stderr,
    );
    exitCode = code;
    return;
  }

  stderr.write(promptTraceUsage);
  exitCode = recordInvalidInputExitCode;
}
