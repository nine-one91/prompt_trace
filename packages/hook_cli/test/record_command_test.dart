import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_hook_cli/commands/record_command.dart';
import 'package:prompt_trace_storage/storage.dart';
import 'package:test/test.dart';

void main() {
  group('RecordCommand', () {
    test('requires record command arguments', () async {
      final stderr = StringBuffer();

      final exitCode = await const RecordCommand().run(
        arguments: const ['record', '--event', 'start'],
        stdin: const Stream<List<int>>.empty(),
        stderr: stderr,
      );

      expect(exitCode, 1);
      expect(stderr.toString(), contains('--db'));
      expect(stderr.toString(), contains('--repo'));
    });

    test('rejects unsupported events', () async {
      final stderr = StringBuffer();

      final exitCode = await const RecordCommand().run(
        arguments: const [
          'record',
          '--event',
          'middle',
          '--db',
          '/tmp/prompttrace.db',
          '--repo',
          '/tmp/repo',
        ],
        stdin: _stdinJson(const {'session_id': 'session-1'}),
        stderr: stderr,
      );

      expect(exitCode, 1);
      expect(stderr.toString(), contains('Unsupported event'));
    });

    test('invalid JSON payload returns invalid argument exit code', () async {
      final stderr = StringBuffer();

      final exitCode = await const RecordCommand().run(
        arguments: const [
          'record',
          '--event',
          'start',
          '--db',
          '/tmp/prompttrace.db',
          '--repo',
          '/tmp/repo',
        ],
        stdin: Stream.value(utf8.encode('{not json')),
        stderr: stderr,
      );

      expect(exitCode, 1);
      expect(stderr.toString(), contains('Invalid JSON'));
    });

    test('git collection failure returns 3', () async {
      final tempDir = Directory.systemTemp.createTempSync('prompttrace_cli_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final dbPath = '${tempDir.path}/prompttrace.db';
      final missingRepo = '${tempDir.path}/missing-repo';

      final exitCode = await const RecordCommand().run(
        arguments: [
          'record',
          '--event',
          'start',
          '--db',
          dbPath,
          '--repo',
          missingRepo,
        ],
        stdin: _stdinJson(const {
          'session_id': 'session-1',
          'prompt': 'Collect this session.',
        }),
        stderr: StringBuffer(),
      );

      expect(exitCode, 3);
    });

    test(
      'records an initialized Git repository before its first commit',
      () async {
        final tempDir = Directory.systemTemp.createTempSync('prompttrace_cli_');
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final repo = Directory('${tempDir.path}/repo')..createSync();
        await _initGitRepoWithoutCommit(repo);
        final dbPath = '${tempDir.path}/prompttrace.db';

        await _expectRecordSuccess(
          event: 'start',
          dbPath: dbPath,
          repoPath: repo.path,
          payload: const {
            'session_id': 'claude-session-empty',
            'prompt': 'Record this empty repository.',
          },
        );
        await _expectRecordSuccess(
          event: 'end',
          dbPath: dbPath,
          repoPath: repo.path,
          payload: const {
            'session_id': 'claude-session-empty',
            'status': 'completed',
          },
        );

        final database = PromptTraceDatabase.open(dbPath);
        addTearDown(database.close);
        final records = await SqliteSessionRepository(database).listSessions();

        expect(records, hasLength(1));
        expect(records.single.session.baselineCommit, 'unborn');
        expect(records.single.session.baselineDirty, isFalse);
        expect(records.single.session.status, SessionStatus.completed);
        expect(records.single.result, isNotNull);
      },
    );

    test('records each Claude prompt turn as a separate session', () async {
      final tempDir = Directory.systemTemp.createTempSync('prompttrace_cli_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final repo = Directory('${tempDir.path}/repo')..createSync();
      await _initGitRepo(repo);
      final dbPath = '${tempDir.path}/prompttrace.db';

      await _expectRecordSuccess(
        event: 'start',
        dbPath: dbPath,
        repoPath: repo.path,
        payload: const {
          'session_id': 'claude-session-1',
          'transcript_path': '/tmp/claude-session-1.jsonl',
          'prompt': 'First prompt.',
        },
      );
      await _expectRecordSuccess(
        event: 'end',
        dbPath: dbPath,
        repoPath: repo.path,
        payload: const {
          'session_id': 'claude-session-1',
          'transcript_path': '/tmp/claude-session-1.jsonl',
        },
      );
      await _expectRecordSuccess(
        event: 'start',
        dbPath: dbPath,
        repoPath: repo.path,
        payload: const {
          'session_id': 'claude-session-1',
          'transcript_path': '/tmp/claude-session-1.jsonl',
          'prompt': 'Second prompt.',
        },
      );
      await _expectRecordSuccess(
        event: 'end',
        dbPath: dbPath,
        repoPath: repo.path,
        payload: const {
          'session_id': 'claude-session-1',
          'transcript_path': '/tmp/claude-session-1.jsonl',
        },
      );

      final database = PromptTraceDatabase.open(dbPath);
      addTearDown(database.close);
      final records = await SqliteSessionRepository(database).listSessions();

      expect(records, hasLength(2));
      expect(records.map((record) => record.session.prompt), [
        'Second prompt.',
        'First prompt.',
      ]);
      expect(
        records.map((record) => record.session.status),
        everyElement(SessionStatus.completed),
      );
      expect(records.every((record) => record.result != null), isTrue);
    });

    test('replayed Claude start without occurred_at is idempotent', () async {
      final tempDir = Directory.systemTemp.createTempSync('prompttrace_cli_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final repo = Directory('${tempDir.path}/repo')..createSync();
      await _initGitRepo(repo);
      final dbPath = '${tempDir.path}/prompttrace.db';

      const startPayload = {
        'session_id': 'claude-session-1',
        'transcript_path': '/tmp/claude-session-1.jsonl',
        'prompt': 'Prompt delivered twice.',
      };

      await _expectRecordSuccess(
        event: 'start',
        dbPath: dbPath,
        repoPath: repo.path,
        payload: startPayload,
      );
      await _expectRecordSuccess(
        event: 'start',
        dbPath: dbPath,
        repoPath: repo.path,
        payload: startPayload,
      );
      await _expectRecordSuccess(
        event: 'end',
        dbPath: dbPath,
        repoPath: repo.path,
        payload: const {
          'session_id': 'claude-session-1',
          'transcript_path': '/tmp/claude-session-1.jsonl',
        },
      );

      final database = PromptTraceDatabase.open(dbPath);
      addTearDown(database.close);
      final records = await SqliteSessionRepository(database).listSessions();

      expect(records, hasLength(1));
      expect(records.single.session.prompt, 'Prompt delivered twice.');
      expect(records.single.session.status, SessionStatus.completed);
      expect(records.single.result, isNotNull);
    });
  });
}

Stream<List<int>> _stdinJson(Map<String, Object?> payload) {
  return Stream.value(utf8.encode(jsonEncode(payload)));
}

Future<void> _expectRecordSuccess({
  required String event,
  required String dbPath,
  required String repoPath,
  required Map<String, Object?> payload,
}) async {
  final stderr = StringBuffer();
  final exitCode = await const RecordCommand().run(
    arguments: ['record', '--event', event, '--db', dbPath, '--repo', repoPath],
    stdin: _stdinJson(payload),
    stderr: stderr,
  );

  expect(exitCode, recordSuccessExitCode, reason: stderr.toString());
}

Future<void> _initGitRepo(Directory repo) async {
  await _initGitRepoWithoutCommit(repo);
  File('${repo.path}/README.md').writeAsStringSync('fixture\n');
  await _runGit(repo, ['add', 'README.md']);
  await _runGit(repo, ['commit', '-m', 'Initial commit']);
}

Future<void> _initGitRepoWithoutCommit(Directory repo) async {
  await _runGit(repo, ['init']);
  await _runGit(repo, ['config', 'user.email', 'prompttrace@example.test']);
  await _runGit(repo, ['config', 'user.name', 'PromptTrace']);
}

Future<void> _runGit(Directory repo, List<String> arguments) async {
  final result = await Process.run(
    'git',
    arguments,
    workingDirectory: repo.path,
  );
  if (result.exitCode != 0) {
    throw StateError('git ${arguments.join(' ')} failed: ${result.stderr}');
  }
}
