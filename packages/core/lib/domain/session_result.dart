import 'captured_command.dart';
import 'file_stats.dart';
import 'reliability.dart';
import 'token_usage.dart';

final class SessionResult {
  const SessionResult({
    required this.id,
    required this.sessionId,
    this.responseText = '',
    this.tokenUsage = const TokenUsage(),
    required this.finalStatus,
    required this.gitDiff,
    required this.changedFiles,
    required this.untrackedFiles,
    required this.fileStats,
    required this.capturedCommands,
    required this.reliability,
    required this.createdAt,
  });

  factory SessionResult.fromBaseline({
    required String id,
    required String sessionId,
    String responseText = '',
    TokenUsage tokenUsage = const TokenUsage(),
    required String finalStatus,
    required String gitDiff,
    required List<String> changedFiles,
    required List<String> untrackedFiles,
    required FileStats fileStats,
    required List<CapturedCommand> capturedCommands,
    required bool baselineDirty,
    required DateTime createdAt,
  }) {
    return SessionResult(
      id: id,
      sessionId: sessionId,
      responseText: responseText,
      tokenUsage: tokenUsage,
      finalStatus: finalStatus,
      gitDiff: gitDiff,
      changedFiles: changedFiles,
      untrackedFiles: untrackedFiles,
      fileStats: fileStats,
      capturedCommands: capturedCommands,
      reliability: reliabilityForBaseline(baselineDirty: baselineDirty),
      createdAt: createdAt,
    );
  }

  static Reliability reliabilityForBaseline({required bool baselineDirty}) {
    return baselineDirty ? Reliability.low : Reliability.high;
  }

  final String id;
  final String sessionId;
  final String responseText;
  final TokenUsage tokenUsage;
  final String finalStatus;
  final String gitDiff;
  final List<String> changedFiles;
  final List<String> untrackedFiles;
  final FileStats fileStats;
  final List<CapturedCommand> capturedCommands;
  final Reliability reliability;
  final DateTime createdAt;
}
