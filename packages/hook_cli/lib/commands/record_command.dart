import 'dart:io' hide stdin, stdout, stderr;

import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_git/git.dart';
import 'package:prompt_trace_providers/providers.dart';
import 'package:prompt_trace_review/review.dart';
import 'package:prompt_trace_storage/storage.dart';

import '../claude_turn_correlator.dart';
import '../claude_transcript_reader.dart';
import '../hook_event_reader.dart';
import 'usage.dart';

const recordSuccessExitCode = 0;
const recordInvalidInputExitCode = 1;
const recordStorageFailureExitCode = 2;
const recordGitFailureExitCode = 3;

final class RecordCommand {
  const RecordCommand({
    HookEventReader reader = const HookEventReader(),
    ProviderAdapter adapter = const ClaudeCodeAdapter(),
    ClaudeTurnCorrelator turnCorrelator = const ClaudeTurnCorrelator(),
    ClaudeTranscriptReader transcriptReader = const ClaudeTranscriptReader(),
  }) : _reader = reader,
       _adapter = adapter,
       _turnCorrelator = turnCorrelator,
       _transcriptReader = transcriptReader;

  final HookEventReader _reader;
  final ProviderAdapter _adapter;
  final ClaudeTurnCorrelator _turnCorrelator;
  final ClaudeTranscriptReader _transcriptReader;

  Future<int> run({
    required List<String> arguments,
    required Stream<List<int>> stdin,
    StringSink? stdout,
    StringSink? stderr,
  }) async {
    final parsed = _RecordArguments.parse(arguments);
    if (parsed == null) {
      final event = _argumentValue(arguments, '--event');
      if (event != null && event != 'start' && event != 'end') {
        stderr?.writeln('Unsupported event "$event".');
      } else {
        stderr?.writeln('Invalid record arguments.');
      }
      stderr?.write(recordUsage);
      return recordInvalidInputExitCode;
    }

    final payloadResult = await _reader.readFromStream(stdin);
    if (payloadResult is HookEventReadFailure) {
      stderr?.writeln(payloadResult.errorMessage);
      return recordInvalidInputExitCode;
    }

    final payload = {
      ...payloadResult.payload,
      'event': parsed.event,
      'repo_path': parsed.repoPath,
    };
    late final Map<String, Object?> correlatedPayload;
    try {
      correlatedPayload = await _turnCorrelator.correlate(
        payload: payload,
        event: parsed.event,
        dbPath: parsed.dbPath,
        repoPath: parsed.repoPath,
      );
    } on FileSystemException catch (error) {
      stderr?.writeln('Storage failure: ${error.message}');
      return recordStorageFailureExitCode;
    }

    final enrichedPayload = parsed.event == 'end'
        ? await _transcriptReader.enrich(correlatedPayload)
        : correlatedPayload;

    final adapterResult = _adapter.convert(enrichedPayload);
    if (adapterResult is ProviderAdapterFailure) {
      stderr?.writeln(adapterResult.errorMessage);
      return recordInvalidInputExitCode;
    }

    PromptTraceDatabase? database;
    try {
      database = PromptTraceDatabase.open(parsed.dbPath);
      final sessionRepository = SqliteSessionRepository(database);
      final collector = SessionCollector(
        sessionRepository: sessionRepository,
        gitRepository: const ProcessGitRepository(),
        reviewRepository: const RuleBasedReviewRepository(
          language: ReviewLanguage.korean,
        ),
      );
      final event = adapterResult.event!;

      await collector.collect(event);

      if (event is SessionEnded) {
        final record = await sessionRepository.findSessionById(event.sessionId);
        final errorMessage = record?.session.errorMessage;
        if (errorMessage != null &&
            errorMessage.startsWith('Git collection failed:')) {
          stderr?.writeln(errorMessage);
          return recordGitFailureExitCode;
        }
      }
    } on GitRepositoryException catch (error) {
      stderr?.writeln('Git collection failed: ${error.message}');
      return recordGitFailureExitCode;
    } on FileSystemException catch (error) {
      stderr?.writeln('Storage failure: ${error.message}');
      return recordStorageFailureExitCode;
    } catch (error) {
      stderr?.writeln('Storage failure: $error');
      return recordStorageFailureExitCode;
    } finally {
      database?.close();
    }

    stdout?.writeln('Recorded ${parsed.event} event.');
    return recordSuccessExitCode;
  }
}

final class _RecordArguments {
  const _RecordArguments({
    required this.event,
    required this.dbPath,
    required this.repoPath,
  });

  final String event;
  final String dbPath;
  final String repoPath;

  static _RecordArguments? parse(List<String> arguments) {
    if (arguments.isEmpty || arguments.first != 'record') {
      return null;
    }

    String? event;
    String? dbPath;
    String? repoPath;

    for (var index = 1; index < arguments.length; index += 1) {
      final argument = arguments[index];
      if (argument == '--event') {
        event = _valueAfter(arguments, index);
        index += 1;
      } else if (argument == '--db') {
        dbPath = _valueAfter(arguments, index);
        index += 1;
      } else if (argument == '--repo') {
        repoPath = _valueAfter(arguments, index);
        index += 1;
      } else {
        return null;
      }
    }

    final parsedEvent = event;
    if (parsedEvent != 'start' && parsedEvent != 'end') {
      return null;
    }
    final validEvent = parsedEvent!;

    if (dbPath == null ||
        dbPath.isEmpty ||
        repoPath == null ||
        repoPath.isEmpty) {
      return null;
    }

    return _RecordArguments(
      event: validEvent,
      dbPath: dbPath,
      repoPath: repoPath,
    );
  }
}

String? _valueAfter(List<String> arguments, int index) {
  final valueIndex = index + 1;
  if (valueIndex >= arguments.length) {
    return null;
  }

  final value = arguments[valueIndex];
  if (value.startsWith('--')) {
    return null;
  }

  return value;
}

String? _argumentValue(List<String> arguments, String option) {
  final index = arguments.indexOf(option);
  if (index == -1) {
    return null;
  }

  return _valueAfter(arguments, index);
}
