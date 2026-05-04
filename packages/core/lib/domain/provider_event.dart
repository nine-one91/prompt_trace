import 'session_status.dart';
import 'token_usage.dart';

sealed class ProviderEvent {
  const ProviderEvent({
    required this.sessionId,
    required this.provider,
    required this.occurredAt,
    this.rawMetadata = const <String, Object?>{},
  });

  final String sessionId;
  final String provider;
  final DateTime occurredAt;
  final Map<String, Object?> rawMetadata;
}

final class SessionStarted extends ProviderEvent {
  const SessionStarted({
    required super.sessionId,
    required super.provider,
    required super.occurredAt,
    required this.prompt,
    required this.repoPath,
    super.rawMetadata,
    this.model = 'unknown',
  });

  final String model;
  final String prompt;
  final String repoPath;
}

final class SessionEnded extends ProviderEvent {
  const SessionEnded({
    required super.sessionId,
    required super.provider,
    required super.occurredAt,
    required this.status,
    this.errorMessage,
    this.responseText = '',
    this.tokenUsage = const TokenUsage(),
    super.rawMetadata,
  });

  final SessionStatus status;
  final String? errorMessage;
  final String responseText;
  final TokenUsage tokenUsage;
}
