import 'dart:convert';
import 'dart:io';

import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_storage/storage.dart';
import 'package:test/test.dart';

void main() {
  group('PromptTrace MVP CLI-to-DB flow', () {
    late Directory tempDir;
    late Directory repo;
    late String dbPath;

    setUp(() async {
      tempDir = Directory.systemTemp.createTempSync('prompttrace_e2e_');
      repo = Directory('${tempDir.path}/repo')..createSync();
      dbPath = '${tempDir.path}/prompttrace.sqlite';
      await _createRepository(repo);
    });

    tearDown(() {
      tempDir.deleteSync(recursive: true);
    });

    test(
      'records clean baseline session with tracked and untracked results',
      () async {
        final start = await _runCli(
          ['record', '--event', 'start', '--db', dbPath, '--repo', repo.path],
          const {
            'session_id': 'clean-session',
            'prompt': 'Update tracked file and create one untracked file.',
            'model': 'sonnet',
            'occurred_at': '2026-05-04T12:00:00.000Z',
          },
        );
        expect(start.exitCode, 0, reason: start.stderr);

        File('${repo.path}/tracked.txt').writeAsStringSync('updated\n');
        File('${repo.path}/new_note.txt').writeAsStringSync('new\n');

        final end = await _runCli(
          ['record', '--event', 'end', '--db', dbPath, '--repo', repo.path],
          const {
            'session_id': 'clean-session',
            'status': 'completed',
            'occurred_at': '2026-05-04T12:02:00.000Z',
          },
        );
        expect(end.exitCode, 0, reason: end.stderr);

        final records = await _records(dbPath);
        final record = records.single;

        expect(records, hasLength(1));
        expect(record.session.id, 'clean-session');
        expect(record.session.baselineDirty, isFalse);
        expect(record.result, isNotNull);
        expect(record.result!.changedFiles, contains('tracked.txt'));
        expect(record.result!.untrackedFiles, contains('new_note.txt'));
        expect(record.result!.reliability, Reliability.high);
        expect(record.review, isNotNull);
        expect(record.review!.status, ReviewStatus.completed);
      },
    );

    test('marks dirty baseline session as low reliability', () async {
      File(
        '${repo.path}/tracked.txt',
      ).writeAsStringSync('dirty before start\n');

      final start = await _runCli(
        ['record', '--event', 'start', '--db', dbPath, '--repo', repo.path],
        const {
          'session_id': 'dirty-session',
          'prompt': 'Continue from a dirty worktree.',
          'model': 'sonnet',
          'occurred_at': '2026-05-04T13:00:00.000Z',
        },
      );
      expect(start.exitCode, 0, reason: start.stderr);

      File('${repo.path}/tracked.txt').writeAsStringSync('dirty after end\n');

      final end = await _runCli(
        ['record', '--event', 'end', '--db', dbPath, '--repo', repo.path],
        const {
          'session_id': 'dirty-session',
          'status': 'completed',
          'occurred_at': '2026-05-04T13:01:00.000Z',
        },
      );
      expect(end.exitCode, 0, reason: end.stderr);

      final records = await _records(dbPath);
      final record = records.single;

      expect(records, hasLength(1));
      expect(record.session.id, 'dirty-session');
      expect(record.session.baselineDirty, isTrue);
      expect(record.result, isNotNull);
      expect(record.result!.reliability, Reliability.low);
      expect(record.session.baselineStatus, contains('tracked.txt'));
    });
  });
}

Future<List<SessionRecord>> _records(String dbPath) async {
  final database = PromptTraceDatabase.open(dbPath);
  try {
    return await SessionDao(database).listRecentSessions(limit: 10);
  } finally {
    database.close();
  }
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

  process.stdin.write(jsonEncode(payload));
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
