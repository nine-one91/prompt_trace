import 'dart:convert';
import 'dart:io';

import 'package:prompt_trace_core/core.dart';

final class ClaudeTranscriptReader {
  const ClaudeTranscriptReader();

  Future<Map<String, Object?>> enrich(Map<String, Object?> payload) async {
    final transcriptPath = _stringValue(payload['transcript_path']);
    if (transcriptPath == null) {
      return payload;
    }

    late final _TranscriptSummary? summary;
    try {
      summary = await _readSummary(
        transcriptPath: transcriptPath,
        startedAt: _dateTimeValue(payload['prompttrace_started_at']),
        endedAt: _dateTimeValue(payload['occurred_at']),
      );
    } on FileSystemException {
      return payload;
    }
    if (summary == null) {
      return payload;
    }

    final enriched = Map<String, Object?>.of(payload);
    if (_stringValue(enriched['response_text']) == null &&
        _stringValue(enriched['last_assistant_message']) == null &&
        summary.responseText.isNotEmpty) {
      enriched['response_text'] = summary.responseText;
    }
    if (enriched['token_usage'] == null &&
        enriched['usage'] == null &&
        !summary.tokenUsage.isEmpty) {
      enriched['token_usage'] = {
        'input_tokens': summary.tokenUsage.inputTokens,
        'output_tokens': summary.tokenUsage.outputTokens,
      };
    }

    return enriched;
  }
}

Future<_TranscriptSummary?> _readSummary({
  required String transcriptPath,
  required DateTime? startedAt,
  required DateTime? endedAt,
}) async {
  final file = File(_expandHome(transcriptPath));
  if (!await file.exists()) {
    return null;
  }

  final entries = <_AssistantEntry>[];
  var index = 0;
  await for (final line
      in file
          .openRead()
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
    index += 1;
    final entry = _assistantEntryFromLine(
      line: line,
      fallbackId: 'assistant-entry-$index',
      startedAt: startedAt,
      endedAt: endedAt,
    );
    if (entry != null) {
      entries.add(entry);
    }
  }

  if (entries.isEmpty) {
    return null;
  }

  final responseText = entries.last.responseText;
  final usageEntries = startedAt == null ? [entries.last] : entries;

  return _TranscriptSummary(
    responseText: responseText,
    tokenUsage: _sumTokenUsage(usageEntries),
  );
}

_AssistantEntry? _assistantEntryFromLine({
  required String line,
  required String fallbackId,
  required DateTime? startedAt,
  required DateTime? endedAt,
}) {
  if (line.trim().isEmpty) {
    return null;
  }

  late final Object? decoded;
  try {
    decoded = jsonDecode(line);
  } on FormatException {
    return null;
  }

  if (decoded is! Map<Object?, Object?> || decoded['type'] != 'assistant') {
    return null;
  }

  final timestamp = _dateTimeValue(decoded['timestamp']);
  if (timestamp != null &&
      ((startedAt != null && timestamp.isBefore(startedAt)) ||
          (endedAt != null && timestamp.isAfter(endedAt)))) {
    return null;
  }

  final message = decoded['message'];
  if (message is! Map<Object?, Object?>) {
    return null;
  }

  return _AssistantEntry(
    id:
        _stringValue(decoded['requestId']) ??
        _stringValue(message['id']) ??
        fallbackId,
    responseText: _responseTextFromMessage(message),
    tokenUsage: _tokenUsageFromMessage(message),
  );
}

String _responseTextFromMessage(Map<Object?, Object?> message) {
  final content = message['content'];
  if (content is String) {
    return content;
  }

  if (content is! List<Object?>) {
    return '';
  }

  return content
      .whereType<Map<Object?, Object?>>()
      .where((block) => block['type'] == 'text')
      .map((block) => _stringValue(block['text']))
      .whereType<String>()
      .join('\n');
}

TokenUsage _tokenUsageFromMessage(Map<Object?, Object?> message) {
  final usage = message['usage'];
  if (usage is! Map<Object?, Object?>) {
    return const TokenUsage();
  }

  return TokenUsage(
    inputTokens:
        _intValue(usage['input_tokens']) +
        _intValue(usage['cache_creation_input_tokens']) +
        _intValue(usage['cache_read_input_tokens']),
    outputTokens: _intValue(usage['output_tokens']),
  );
}

TokenUsage _sumTokenUsage(List<_AssistantEntry> entries) {
  final seenIds = <String>{};
  var inputTokens = 0;
  var outputTokens = 0;

  for (final entry in entries) {
    if (!seenIds.add(entry.id)) {
      continue;
    }

    inputTokens += entry.tokenUsage.inputTokens;
    outputTokens += entry.tokenUsage.outputTokens;
  }

  return TokenUsage(inputTokens: inputTokens, outputTokens: outputTokens);
}

DateTime? _dateTimeValue(Object? value) {
  final text = _stringValue(value);
  if (text == null) {
    return null;
  }

  return DateTime.tryParse(text)?.toUtc();
}

String? _stringValue(Object? value) {
  if (value is String && value.isNotEmpty) {
    return value;
  }

  return null;
}

int _intValue(Object? value) {
  if (value is int) {
    return value;
  }

  return 0;
}

String _expandHome(String path) {
  if (!path.startsWith('~/')) {
    return path;
  }

  final home = Platform.environment['HOME'];
  if (home == null || home.isEmpty) {
    return path;
  }

  return '$home/${path.substring(2)}';
}

final class _TranscriptSummary {
  const _TranscriptSummary({
    required this.responseText,
    required this.tokenUsage,
  });

  final String responseText;
  final TokenUsage tokenUsage;
}

final class _AssistantEntry {
  const _AssistantEntry({
    required this.id,
    required this.responseText,
    required this.tokenUsage,
  });

  final String id;
  final String responseText;
  final TokenUsage tokenUsage;
}
