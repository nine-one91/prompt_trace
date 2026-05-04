import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:prompt_trace_hook_cli/hook_event_reader.dart';
import 'package:test/test.dart';

void main() {
  group('HookEventReader', () {
    const reader = HookEventReader();
    const payload = {
      'session_id': 'claude-session-001',
      'event': 'start',
      'prompt': 'Add a focused widget test for the empty session list.',
      'repo_path': '/tmp/prompttrace-fixture',
    };

    test('reads JSON from stdin-style byte stream', () async {
      final stream = Stream<List<int>>.value(utf8.encode(jsonEncode(payload)));

      final result = await reader.readFromStream(stream);

      expect(result, isA<HookEventReadSuccess>());
      expect(result.payload['session_id'], 'claude-session-001');
      expect(result.payload['event'], 'start');
      expect(result.exitCode, 0);
    });

    test('reads JSON from file input', () async {
      final tempDir = Directory.systemTemp.createTempSync('prompt_trace_hook_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final file = File('${tempDir.path}/payload.json')
        ..writeAsStringSync(jsonEncode(payload));

      final result = await reader.readFromFile(file.path);

      expect(result, isA<HookEventReadSuccess>());
      expect(result.payload['repo_path'], '/tmp/prompttrace-fixture');
    });

    test('reports invalid JSON with a non-zero CLI-safe error', () async {
      final stream = Stream<List<int>>.value(utf8.encode('{not json'));

      final result = await reader.readFromStream(stream);

      expect(result, isA<HookEventReadFailure>());
      expect(result.exitCode, isNot(0));
      expect(result.errorMessage, contains('Invalid JSON'));
      expect(result.payload, isEmpty);
    });
  });
}
