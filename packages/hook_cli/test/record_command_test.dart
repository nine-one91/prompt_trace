import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:prompt_trace_hook_cli/commands/record_command.dart';
import 'package:test/test.dart';

void main() {
  group('RecordCommand', () {
    test('requires record command arguments', () async {
      final stderr = StringBuffer();

      final exitCode = await const RecordCommand().run(
        arguments: const ['record', '--event', 'start'],
        stdin: const Stream<List<int>>.empty(),
        stderr: stderr,
      );

      expect(exitCode, 1);
      expect(stderr.toString(), contains('--db'));
      expect(stderr.toString(), contains('--repo'));
    });

    test('rejects unsupported events', () async {
      final stderr = StringBuffer();

      final exitCode = await const RecordCommand().run(
        arguments: const [
          'record',
          '--event',
          'middle',
          '--db',
          '/tmp/prompttrace.db',
          '--repo',
          '/tmp/repo',
        ],
        stdin: _stdinJson(const {'session_id': 'session-1'}),
        stderr: stderr,
      );

      expect(exitCode, 1);
      expect(stderr.toString(), contains('Unsupported event'));
    });

    test('invalid JSON payload returns invalid argument exit code', () async {
      final stderr = StringBuffer();

      final exitCode = await const RecordCommand().run(
        arguments: const [
          'record',
          '--event',
          'start',
          '--db',
          '/tmp/prompttrace.db',
          '--repo',
          '/tmp/repo',
        ],
        stdin: Stream.value(utf8.encode('{not json')),
        stderr: stderr,
      );

      expect(exitCode, 1);
      expect(stderr.toString(), contains('Invalid JSON'));
    });

    test('git collection failure returns 3', () async {
      final tempDir = Directory.systemTemp.createTempSync('prompttrace_cli_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final dbPath = '${tempDir.path}/prompttrace.db';
      final missingRepo = '${tempDir.path}/missing-repo';

      final exitCode = await const RecordCommand().run(
        arguments: [
          'record',
          '--event',
          'start',
          '--db',
          dbPath,
          '--repo',
          missingRepo,
        ],
        stdin: _stdinJson(const {
          'session_id': 'session-1',
          'prompt': 'Collect this session.',
        }),
        stderr: StringBuffer(),
      );

      expect(exitCode, 3);
    });
  });
}

Stream<List<int>> _stdinJson(Map<String, Object?> payload) {
  return Stream.value(utf8.encode(jsonEncode(payload)));
}
