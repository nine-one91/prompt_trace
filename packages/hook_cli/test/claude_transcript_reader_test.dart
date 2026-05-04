import 'dart:convert';
import 'dart:io';

import 'package:prompt_trace_hook_cli/claude_transcript_reader.dart';
import 'package:test/test.dart';

void main() {
  group('ClaudeTranscriptReader', () {
    test('enriches end payload with response text and token usage', () async {
      final tempDir = Directory.systemTemp.createTempSync(
        'prompttrace_transcript_',
      );
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final transcript = File('${tempDir.path}/transcript.jsonl');
      _writeTranscript(transcript);

      final enriched = await const ClaudeTranscriptReader().enrich({
        'event': 'end',
        'transcript_path': transcript.path,
        'prompttrace_started_at': '2026-05-04T07:00:30.000Z',
        'occurred_at': '2026-05-04T07:02:00.000Z',
      });

      expect(enriched['response_text'], 'Final response.');
      expect(enriched['token_usage'], {
        'input_tokens': 158,
        'output_tokens': 30,
      });
    });
  });
}

void _writeTranscript(File transcript) {
  final rows = [
    {
      'type': 'assistant',
      'timestamp': '2026-05-04T07:00:00.000Z',
      'message': {
        'id': 'old-message',
        'content': [
          {'type': 'text', 'text': 'Previous response.'},
        ],
        'usage': {'input_tokens': 1, 'output_tokens': 1},
      },
    },
    {
      'type': 'assistant',
      'timestamp': '2026-05-04T07:01:00.000Z',
      'message': {
        'id': 'turn-message-1',
        'content': [
          {'type': 'text', 'text': 'Intermediate response.'},
        ],
        'usage': {
          'input_tokens': 100,
          'cache_creation_input_tokens': 5,
          'cache_read_input_tokens': 3,
          'output_tokens': 20,
        },
      },
    },
    {
      'type': 'assistant',
      'timestamp': '2026-05-04T07:01:30.000Z',
      'message': {
        'id': 'turn-message-2',
        'content': [
          {'type': 'text', 'text': 'Final response.'},
        ],
        'usage': {'input_tokens': 50, 'output_tokens': 10},
      },
    },
  ];

  transcript.writeAsStringSync(rows.map(jsonEncode).join('\n'));
}
