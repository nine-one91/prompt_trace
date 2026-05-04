import 'dart:convert';
import 'dart:io';

import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_storage/storage.dart';
import 'package:test/test.dart';

void main() {
  group('PromptTrace Hook CLI integration', () {
    late Directory tempDir;
    late Directory repo;
    late String dbPath;

    setUp(() async {
      tempDir = Directory.systemTemp.createTempSync('prompttrace_cli_int_');
      repo = Directory('${tempDir.path}/repo')..createSync();
      dbPath = '${tempDir.path}/prompttrace.db';
      await _createRepository(repo);
    });

    tearDown(() {
      tempDir.deleteSync(recursive: true);
    });

    test('help lists record command options', () async {
      final result = await _runCli(const ['--help'], const {});

      expect(result.exitCode, 0);
      expect(result.stdout, contains('record'));
      expect(result.stdout, contains('--event'));
      expect(result.stdout, contains('--db'));
      expect(result.stdout, contains('--repo'));
    });

    test(
      'start and end record Session, Result, and Review without the app running',
      () async {
        final start = await _runCli(
          ['record', '--event', 'start', '--db', dbPath, '--repo', repo.path],
          const {
            'session_id': 'claude-session-cli-1',
            'prompt': 'Update tracked.txt and verify with dart test.',
            'model': 'unknown',
            'occurred_at': '2026-05-04T11:00:00.000Z',
          },
        );

        expect(start.exitCode, 0, reason: start.stderr);

        File('${repo.path}/tracked.txt').writeAsStringSync('updated\n');
        File('${repo.path}/untracked.txt').writeAsStringSync('new\n');

        final end = await _runCli(
          ['record', '--event', 'end', '--db', dbPath, '--repo', repo.path],
          const {
            'session_id': 'claude-session-cli-1',
            'status': 'completed',
            'occurred_at': '2026-05-04T11:01:00.000Z',
          },
        );

        expect(end.exitCode, 0, reason: end.stderr);

        final database = PromptTraceDatabase.open(dbPath);
        addTearDown(database.close);

        final records = await SessionDao(database).listRecentSessions();
        final record = records.single;

        expect(record, isNotNull);
        expect(record.session.id, startsWith('claude-session-cli-1:'));
        expect(
          record.session.metadata,
          containsPair('claude_session_id', 'claude-session-cli-1'),
        );
        expect(
          record.session.metadata,
          containsPair('prompttrace_turn_id', record.session.id),
        );
        expect(record.session.status, SessionStatus.completed);
        expect(record.session.repoPath, repo.path);
        expect(record.session.latencyMs, 60000);
        expect(record.session.baselineDirty, isFalse);
        expect(record.result, isNotNull);
        expect(record.result!.changedFiles, ['tracked.txt']);
        expect(record.result!.untrackedFiles, ['untracked.txt']);
        expect(record.result!.reliability, Reliability.high);
        expect(record.review, isNotNull);
        expect(record.review!.status, ReviewStatus.completed);
        expect(record.review!.reviewer, 'rule-based');
      },
    );
  });
}

Future<_CliRunResult> _runCli(
  List<String> arguments,
  Map<String, Object?> payload,
) async {
  final process = await Process.start('dart', [
    'run',
    'bin/prompttrace.dart',
    ...arguments,
  ], workingDirectory: Directory.current.path);

  if (payload.isNotEmpty) {
    process.stdin.write(jsonEncode(payload));
  }
  await process.stdin.close();

  final stdout = await utf8.decoder.bind(process.stdout).join();
  final stderr = await utf8.decoder.bind(process.stderr).join();
  final exitCode = await process.exitCode;

  return _CliRunResult(exitCode: exitCode, stdout: stdout, stderr: stderr);
}

Future<void> _createRepository(Directory repo) async {
  await _runGit(repo, ['init', '--initial-branch=main']);
  await _runGit(repo, ['config', 'user.email', 'prompttrace@example.test']);
  await _runGit(repo, ['config', 'user.name', 'PromptTrace Test']);

  File('${repo.path}/tracked.txt').writeAsStringSync('initial\n');
  await _runGit(repo, ['add', 'tracked.txt']);
  await _runGit(repo, ['commit', '-m', 'initial commit']);
}

Future<void> _runGit(Directory repo, List<String> arguments) async {
  final result = await Process.run(
    'git',
    arguments,
    workingDirectory: repo.path,
  );

  if (result.exitCode != 0) {
    fail('git ${arguments.join(' ')} failed: ${result.stderr}');
  }
}

final class _CliRunResult {
  const _CliRunResult({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });

  final int exitCode;
  final String stdout;
  final String stderr;
}
