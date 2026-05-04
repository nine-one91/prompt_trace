import 'session_status.dart';

final class Session {
  const Session({
    required this.id,
    required this.provider,
    required this.prompt,
    required this.repoPath,
    required this.branch,
    required this.startedAt,
    required this.baselineCommit,
    required this.baselineDirty,
    this.model = 'unknown',
    this.endedAt,
    this.latencyMs,
    this.status = SessionStatus.running,
    this.errorMessage,
    this.baselineStatus = '',
    this.metadata = const <String, Object?>{},
  });

  final String id;
  final String provider;
  final String model;
  final String prompt;
  final String repoPath;
  final String branch;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int? latencyMs;
  final SessionStatus status;
  final String? errorMessage;
  final String baselineCommit;
  final String baselineStatus;
  final bool baselineDirty;
  final Map<String, Object?> metadata;
}
