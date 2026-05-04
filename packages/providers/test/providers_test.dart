import 'dart:convert';
import 'dart:io';

import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_providers/providers.dart';
import 'package:test/test.dart';

void main() {
  test('ClaudeCodeAdapter declares the v1 provider id', () {
    const adapter = ClaudeCodeAdapter();

    expect(adapter.providerId, 'claude-code');
  });

  group('ClaudeCodeAdapter converts hook payloads', () {
    const adapter = ClaudeCodeAdapter();

    test('start payload becomes SessionStarted', () {
      final payload = _fixture('claude_session_started.json');

      final result = adapter.convert(payload);

      expect(result, isA<ProviderAdapterSuccess>());
      final event = result.event;
      expect(event, isA<SessionStarted>());
      final started = event as SessionStarted;
      expect(started.sessionId, 'claude-session-001');
      expect(started.provider, 'claude-code');
      expect(started.model, 'unknown');
      expect(
        started.prompt,
        'Add a focused widget test for the empty session list.',
      );
      expect(started.repoPath, '/tmp/prompttrace-fixture');
      expect(started.occurredAt, DateTime.utc(2026, 5, 4, 7));
      expect(jsonEncode(started.rawMetadata), contains('fixture-start'));
      expect(jsonEncode(started.rawMetadata), contains('transcript_path'));
    });

    test(
      'end payload becomes SessionEnded with the same stable session id',
      () {
        final payload = _fixture('claude_session_ended.json');

        final result = adapter.convert(payload);

        expect(result, isA<ProviderAdapterSuccess>());
        final event = result.event;
        expect(event, isA<SessionEnded>());
        final ended = event as SessionEnded;
        expect(ended.sessionId, 'claude-session-001');
        expect(ended.provider, 'claude-code');
        expect(ended.status, SessionStatus.completed);
        expect(ended.occurredAt, DateTime.utc(2026, 5, 4, 7, 2));
        expect(
          ended.responseText,
          'Added a focused empty-state widget test and verified it passes.',
        );
        expect(ended.tokenUsage.inputTokens, 135);
        expect(ended.tokenUsage.outputTokens, 42);
        expect(jsonEncode(ended.rawMetadata), contains('fixture-end'));
      },
    );

    test('missing model becomes unknown', () {
      final payload = _fixture('claude_session_started.json')..remove('model');

      final result = adapter.convert(payload);
      final event = result.event as SessionStarted;

      expect(event.model, 'unknown');
    });

    test('malformed payload returns a readable adapter error', () {
      final result = adapter.convert(const {'event': 42, 'session_id': 'abc'});

      expect(result, isA<ProviderAdapterFailure>());
      expect(result.isSuccess, isFalse);
      expect(result.errorCode, 'invalid-payload');
      expect(result.errorMessage, contains('event'));
    });

    test('missing session_id returns an invalid-payload error', () {
      final payload = _fixture('claude_session_started.json')
        ..remove('session_id');

      final result = adapter.convert(payload);

      expect(result, isA<ProviderAdapterFailure>());
      expect(result.errorCode, 'invalid-payload');
      expect(result.errorMessage, contains('session_id'));
    });
  });
}

Map<String, Object?> _fixture(String name) {
  final source = File('test/fixtures/$name').readAsStringSync();

  return Map<String, Object?>.from(jsonDecode(source) as Map);
}
