import 'dart:io';

import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_git/git.dart';
import 'package:test/test.dart';

void main() {
  group('ProcessGitRepository', () {
    late Directory repo;
    late ProcessGitRepository repository;

    setUp(() async {
      repo = Directory.systemTemp.createTempSync('prompt_trace_git_repo_');
      repository = const ProcessGitRepository();
      await _createRepository(repo);
    });

    tearDown(() {
      repo.deleteSync(recursive: true);
    });

    test('implements the core GitRepository contract', () {
      expect(repository, isA<GitRepository>());
    });

    test('collects branch, baseline, and final diff data', () async {
      File('${repo.path}/tracked.txt').writeAsStringSync('updated\n');
      File('${repo.path}/untracked.txt').writeAsStringSync('new\n');

      final branch = await repository.currentBranch(repoPath: repo.path);
      final head = await repository.headCommit(repoPath: repo.path);
      final status = await repository.statusShort(repoPath: repo.path);
      final diff = await repository.changedDiff(repoPath: repo.path);
      final changedFiles = await repository.changedFiles(repoPath: repo.path);
      final untrackedFiles = await repository.untrackedFiles(
        repoPath: repo.path,
      );
      final stats = await repository.fileStats(repoPath: repo.path);

      expect(branch, 'main');
      expect(head, isNotEmpty);
      expect(status, contains(' M tracked.txt'));
      expect(diff, contains('diff --git a/tracked.txt b/tracked.txt'));
      expect(changedFiles, ['tracked.txt']);
      expect(untrackedFiles, ['untracked.txt']);
      expect(stats.modified, 1);
    });

    test('throws a readable exception for invalid repositories', () async {
      final outsideRepo = Directory.systemTemp.createTempSync('not_git_repo_');
      addTearDown(() => outsideRepo.deleteSync(recursive: true));

      expect(
        repository.headCommit(repoPath: outsideRepo.path),
        throwsA(
          isA<GitRepositoryException>().having(
            (error) => error.message,
            'message',
            isNotEmpty,
          ),
        ),
      );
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
