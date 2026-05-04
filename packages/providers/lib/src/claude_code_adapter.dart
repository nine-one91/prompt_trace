import 'package:prompt_trace_core/core.dart';

import 'provider_adapter.dart';

final class ClaudeCodeAdapter implements ProviderAdapter {
  const ClaudeCodeAdapter();

  @override
  String get providerId => 'claude-code';

  @override
  ProviderAdapterResult convert(Map<String, Object?> payload) {
    final sessionId = _requiredString(payload, 'session_id');
    if (sessionId == null) {
      return const ProviderAdapterFailure(
        errorCode: 'invalid-payload',
        errorMessage:
            'Claude Code payload is missing required string field "session_id".',
      );
    }

    final eventName = _requiredString(payload, 'event');
    if (eventName == null) {
      return const ProviderAdapterFailure(
        errorCode: 'invalid-payload',
        errorMessage:
            'Claude Code payload is missing required string field "event".',
      );
    }

    final occurredAt = _occurredAt(payload);
    final rawMetadata = Map<String, Object?>.unmodifiable(payload);

    return switch (eventName) {
      'start' => _convertStart(payload, sessionId, occurredAt, rawMetadata),
      'end' => _convertEnd(payload, sessionId, occurredAt, rawMetadata),
      _ => ProviderAdapterFailure(
        errorCode: 'invalid-payload',
        errorMessage: 'Unsupported Claude Code event "$eventName".',
      ),
    };
  }

  ProviderAdapterResult _convertStart(
    Map<String, Object?> payload,
    String sessionId,
    DateTime occurredAt,
    Map<String, Object?> rawMetadata,
  ) {
    final prompt = _requiredString(payload, 'prompt');
    if (prompt == null) {
      return const ProviderAdapterFailure(
        errorCode: 'invalid-payload',
        errorMessage:
            'Claude Code start payload is missing required string field "prompt".',
      );
    }

    final repoPath = _requiredString(payload, 'repo_path');
    if (repoPath == null) {
      return const ProviderAdapterFailure(
        errorCode: 'invalid-payload',
        errorMessage:
            'Claude Code start payload is missing required string field "repo_path".',
      );
    }

    return ProviderAdapterSuccess(
      SessionStarted(
        sessionId: sessionId,
        provider: providerId,
        occurredAt: occurredAt,
        prompt: prompt,
        repoPath: repoPath,
        model: _optionalString(payload, 'model') ?? 'unknown',
        rawMetadata: rawMetadata,
      ),
    );
  }

  ProviderAdapterResult _convertEnd(
    Map<String, Object?> payload,
    String sessionId,
    DateTime occurredAt,
    Map<String, Object?> rawMetadata,
  ) {
    return ProviderAdapterSuccess(
      SessionEnded(
        sessionId: sessionId,
        provider: providerId,
        occurredAt: occurredAt,
        status: _statusFromPayload(payload),
        errorMessage: _optionalString(payload, 'error_message'),
        responseText:
            _optionalString(payload, 'response_text') ??
            _optionalString(payload, 'last_assistant_message') ??
            '',
        tokenUsage: _tokenUsageFromPayload(payload),
        rawMetadata: rawMetadata,
      ),
    );
  }
}

String? _requiredString(Map<String, Object?> payload, String key) {
  final value = payload[key];
  if (value is String && value.isNotEmpty) {
    return value;
  }

  return null;
}

String? _optionalString(Map<String, Object?> payload, String key) {
  final value = payload[key];
  if (value is String && value.isNotEmpty) {
    return value;
  }

  return null;
}

DateTime _occurredAt(Map<String, Object?> payload) {
  final value = _optionalString(payload, 'occurred_at');
  if (value == null) {
    return DateTime.now().toUtc();
  }

  return DateTime.parse(value).toUtc();
}

SessionStatus _statusFromPayload(Map<String, Object?> payload) {
  final value =
      _optionalString(payload, 'status') ?? SessionStatus.completed.name;

  return SessionStatus.values.singleWhere(
    (status) => status.name == value,
    orElse: () => SessionStatus.failed,
  );
}

TokenUsage _tokenUsageFromPayload(Map<String, Object?> payload) {
  final tokenUsage = _tokenUsageFromMap(payload['token_usage']);
  if (!tokenUsage.isEmpty) {
    return tokenUsage;
  }

  return _tokenUsageFromMap(payload['usage']);
}

TokenUsage _tokenUsageFromMap(Object? value) {
  if (value is! Map<Object?, Object?>) {
    return const TokenUsage();
  }

  final inputTokens =
      _intValue(value['input_tokens']) +
      _intValue(value['cache_creation_input_tokens']) +
      _intValue(value['cache_read_input_tokens']);
  final outputTokens = _intValue(value['output_tokens']);

  return TokenUsage(inputTokens: inputTokens, outputTokens: outputTokens);
}

int _intValue(Object? value) {
  if (value is int) {
    return value;
  }

  return 0;
}
