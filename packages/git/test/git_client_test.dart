import 'dart:io';

import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_git/git.dart';
import 'package:test/test.dart';

void main() {
  group('GitClient', () {
    late Directory repo;
    late GitClient client;

    setUp(() async {
      repo = Directory.systemTemp.createTempSync('prompt_trace_git_');
      client = const GitClient();
      await _createRepository(repo);
    });

    tearDown(() {
      repo.deleteSync(recursive: true);
    });

    test('collects current HEAD commit and branch', () async {
      final expectedHead = await _gitOutput(repo, ['rev-parse', 'HEAD']);

      final head = await client.headCommit(repo.path);
      final branch = await client.currentBranch(repo.path);

      expect(head, isA<GitCommandSuccess<String>>());
      expect(head.value, expectedHead);
      expect(branch.value, 'main');
    });

    test('returns an unborn marker before the first commit exists', () async {
      final emptyRepo = Directory.systemTemp.createTempSync(
        'prompt_trace_git_empty_',
      );
      addTearDown(() => emptyRepo.deleteSync(recursive: true));
      await _runGit(emptyRepo, ['init', '--initial-branch=main']);

      final head = await client.headCommit(emptyRepo.path);
      final branch = await client.currentBranch(emptyRepo.path);

      expect(head, isA<GitCommandSuccess<String>>());
      expect(head.value, GitClient.unbornHeadCommit);
      expect(branch.value, 'main');
    });

    test('collects status, tracked diff, and changed files', () async {
      File('${repo.path}/tracked.txt').writeAsStringSync('updated\n');

      final status = await client.statusShort(repo.path);
      final diff = await client.changedDiff(repo.path);
      final changedFiles = await client.changedFiles(repo.path);

      expect(status.value, contains(' M tracked.txt'));
      expect(diff.value, contains('diff --git a/tracked.txt b/tracked.txt'));
      expect(changedFiles.value, ['tracked.txt']);
    });

    test('lists untracked files separately from tracked changes', () async {
      File('${repo.path}/tracked.txt').writeAsStringSync('updated\n');
      File('${repo.path}/untracked.txt').writeAsStringSync('new\n');

      final changedFiles = await client.changedFiles(repo.path);
      final untrackedFiles = await client.untrackedFiles(repo.path);

      expect(changedFiles.value, ['tracked.txt']);
      expect(untrackedFiles.value, ['untracked.txt']);
    });

    test('computes file stats from tracked diff', () async {
      File('${repo.path}/added.txt').writeAsStringSync('added\n');
      await _runGit(repo, ['add', '--intent-to-add', 'added.txt']);
      File('${repo.path}/tracked.txt').deleteSync();

      final stats = await client.fileStats(repo.path);

      expect(stats.value!.added, 1);
      expect(stats.value!.modified, 0);
      expect(stats.value!.deleted, 1);
    });

    test('maps baseline dirty state to reliability', () {
      expect(GitClient.reliabilityForBaselineStatus(''), Reliability.high);
      expect(
        GitClient.reliabilityForBaselineStatus(' M tracked.txt'),
        Reliability.low,
      );
    });

    test('returns typed failure for invalid repositories', () async {
      final outsideRepo = Directory.systemTemp.createTempSync('not_git_');
      addTearDown(() => outsideRepo.deleteSync(recursive: true));

      final head = await client.headCommit(outsideRepo.path);

      expect(head, isA<GitCommandFailure<String>>());
      expect(head.isSuccess, isFalse);
      expect(head.errorMessage, isNotEmpty);
    });
  });
}

Future<void> _createRepository(Directory repo) async {
  await _runGit(repo, ['init', '--initial-branch=main']);
  await _runGit(repo, ['config', 'user.email', 'prompttrace@example.test']);
  await _runGit(repo, ['config', 'user.name', 'PromptTrace Test']);

  File('${repo.path}/tracked.txt').writeAsStringSync('initial\n');
  await _runGit(repo, ['add', 'tracked.txt']);
  await _runGit(repo, ['commit', '-m', 'initial commit']);
}

Future<String> _gitOutput(Directory repo, List<String> arguments) async {
  final result = await _runGit(repo, arguments);

  return (result.stdout as String).trim();
}

Future<ProcessResult> _runGit(Directory repo, List<String> arguments) async {
  final result = await Process.run(
    'git',
    arguments,
    workingDirectory: repo.path,
  );

  if (result.exitCode != 0) {
    fail('git ${arguments.join(' ')} failed: ${result.stderr}');
  }

  return result;
}
