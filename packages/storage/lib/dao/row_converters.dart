import 'dart:convert';

import 'package:prompt_trace_core/core.dart';
import 'package:sqlite3/sqlite3.dart' hide Session;

String encodeDateTime(DateTime value) => value.toUtc().toIso8601String();

DateTime decodeDateTime(Object? value) {
  return DateTime.parse(value! as String).toUtc();
}

DateTime? decodeNullableDateTime(Object? value) {
  if (value == null) {
    return null;
  }

  return decodeDateTime(value);
}

String encodeMetadata(Map<String, Object?> metadata) => jsonEncode(metadata);

Map<String, Object?> decodeMetadata(Object? value) {
  return Map<String, Object?>.from(jsonDecode(value! as String) as Map);
}

String encodeStringList(List<String> values) => jsonEncode(values);

List<String> decodeStringList(Object? value) {
  return (jsonDecode(value! as String) as List).cast<String>();
}

String encodeFileStats(FileStats stats) {
  return jsonEncode({
    'added': stats.added,
    'modified': stats.modified,
    'deleted': stats.deleted,
  });
}

FileStats decodeFileStats(Object? value) {
  final data = Map<String, Object?>.from(jsonDecode(value! as String) as Map);

  return FileStats(
    added: data['added']! as int,
    modified: data['modified']! as int,
    deleted: data['deleted']! as int,
  );
}

String encodeCapturedCommands(List<CapturedCommand> commands) {
  return jsonEncode(commands.map(_capturedCommandToJson).toList());
}

List<CapturedCommand> decodeCapturedCommands(Object? value) {
  final items = jsonDecode(value! as String) as List;

  return items
      .map(
        (item) =>
            _capturedCommandFromJson(Map<String, Object?>.from(item as Map)),
      )
      .toList(growable: false);
}

String encodeReviewFindings(List<ReviewFinding> findings) {
  return jsonEncode(findings.map(_reviewFindingToJson).toList());
}

List<ReviewFinding> decodeReviewFindings(Object? value) {
  final items = jsonDecode(value! as String) as List;

  return items
      .map(
        (item) =>
            _reviewFindingFromJson(Map<String, Object?>.from(item as Map)),
      )
      .toList(growable: false);
}

Session sessionFromRow(Row row) {
  return Session(
    id: row['id']! as String,
    provider: row['provider']! as String,
    model: row['model']! as String,
    prompt: row['prompt']! as String,
    repoPath: row['repo_path']! as String,
    branch: row['branch']! as String,
    startedAt: decodeDateTime(row['started_at']),
    endedAt: decodeNullableDateTime(row['ended_at']),
    latencyMs: row['latency_ms'] as int?,
    status: enumByName(SessionStatus.values, row['status']),
    errorMessage: row['error_message'] as String?,
    baselineCommit: row['baseline_commit']! as String,
    baselineStatus: row['baseline_status']! as String,
    baselineDirty: row['baseline_dirty'] == 1,
    metadata: decodeMetadata(row['metadata_json']),
  );
}

SessionResult resultFromRow(Row row) {
  return SessionResult(
    id: row['id']! as String,
    sessionId: row['session_id']! as String,
    responseText: row['response_text']! as String,
    tokenUsage: TokenUsage(
      inputTokens: row['input_tokens']! as int,
      outputTokens: row['output_tokens']! as int,
    ),
    finalStatus: row['final_status']! as String,
    gitDiff: row['git_diff']! as String,
    changedFiles: decodeStringList(row['changed_files_json']),
    untrackedFiles: decodeStringList(row['untracked_files_json']),
    fileStats: decodeFileStats(row['file_stats_json']),
    capturedCommands: decodeCapturedCommands(row['captured_commands_json']),
    reliability: enumByName(Reliability.values, row['reliability']),
    createdAt: decodeDateTime(row['created_at']),
  );
}

Review reviewFromRow(Row row) {
  final riskLevel = row['risk_level'];

  return Review(
    id: row['id']! as String,
    sessionId: row['session_id']! as String,
    status: enumByName(ReviewStatus.values, row['review_status']),
    requirementScore: row['requirement_score'] as int?,
    riskLevel: riskLevel == null
        ? null
        : enumByName(RiskLevel.values, riskLevel),
    summary: row['summary']! as String,
    findings: decodeReviewFindings(row['findings_json']),
    missingTests: decodeStringList(row['missing_tests_json']),
    promptSuggestions: decodeStringList(row['prompt_suggestions_json']),
    reviewer: row['reviewer']! as String,
    errorMessage: row['error_message'] as String?,
    createdAt: decodeDateTime(row['created_at']),
  );
}

T enumByName<T extends Enum>(List<T> values, Object? name) {
  return values.singleWhere((value) => value.name == name);
}

Map<String, Object?> _capturedCommandToJson(CapturedCommand command) {
  return {
    'command': command.command,
    'exitCode': command.exitCode,
    'stdout': command.stdout,
    'stderr': command.stderr,
    'startedAt': command.startedAt == null
        ? null
        : encodeDateTime(command.startedAt!),
    'endedAt': command.endedAt == null
        ? null
        : encodeDateTime(command.endedAt!),
  };
}

CapturedCommand _capturedCommandFromJson(Map<String, Object?> data) {
  return CapturedCommand(
    command: data['command']! as String,
    exitCode: data['exitCode'] as int?,
    stdout: data['stdout'] as String?,
    stderr: data['stderr'] as String?,
    startedAt: decodeNullableDateTime(data['startedAt']),
    endedAt: decodeNullableDateTime(data['endedAt']),
  );
}

Map<String, Object?> _reviewFindingToJson(ReviewFinding finding) {
  return {
    'title': finding.title,
    'severity': finding.severity.name,
    'filePath': finding.filePath,
    'lineNumber': finding.lineNumber,
    'description': finding.description,
    'recommendation': finding.recommendation,
  };
}

ReviewFinding _reviewFindingFromJson(Map<String, Object?> data) {
  return ReviewFinding(
    title: data['title']! as String,
    severity: enumByName(RiskLevel.values, data['severity']),
    filePath: data['filePath']! as String,
    lineNumber: data['lineNumber'] as int?,
    description: data['description']! as String,
    recommendation: data['recommendation']! as String,
  );
}
