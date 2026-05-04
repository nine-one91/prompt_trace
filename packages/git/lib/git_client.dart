import 'dart:io';

import 'package:prompt_trace_core/core.dart';

import 'diff_parser.dart';

sealed class GitCommandResult<T> {
  const GitCommandResult();

  bool get isSuccess;

  T? get value;

  String get errorMessage;
}

final class GitCommandSuccess<T> extends GitCommandResult<T> {
  const GitCommandSuccess(this.value);

  @override
  final T value;

  @override
  bool get isSuccess => true;

  @override
  String get errorMessage => '';
}

final class GitCommandFailure<T> extends GitCommandResult<T> {
  const GitCommandFailure(this.errorMessage);

  @override
  bool get isSuccess => false;

  @override
  T? get value => null;

  @override
  final String errorMessage;
}

final class GitClient {
  const GitClient();

  static const unbornHeadCommit = 'unborn';

  Future<GitCommandResult<String>> headCommit(String repoPath) async {
    final result = await _runString(repoPath, const [
      'rev-parse',
      '--verify',
      'HEAD',
    ]);
    if (result is GitCommandSuccess<String>) {
      return result;
    }

    if (!_isUnbornHeadError(result.errorMessage)) {
      return result;
    }

    final workTree = await _runString(repoPath, const [
      'rev-parse',
      '--is-inside-work-tree',
    ]);
    if (workTree is GitCommandSuccess<String> && workTree.value == 'true') {
      return const GitCommandSuccess(unbornHeadCommit);
    }

    return result;
  }

  Future<GitCommandResult<String>> currentBranch(String repoPath) {
    return _runString(repoPath, const ['branch', '--show-current']);
  }

  Future<GitCommandResult<String>> statusShort(String repoPath) {
    return _runString(repoPath, const ['status', '--short']);
  }

  Future<GitCommandResult<String>> changedDiff(String repoPath) {
    return _runString(repoPath, const ['diff']);
  }

  Future<GitCommandResult<List<String>>> changedFiles(String repoPath) async {
    final result = await _runString(repoPath, const ['diff', '--name-only']);

    if (result is GitCommandFailure<String>) {
      return GitCommandFailure<List<String>>(result.errorMessage);
    }

    return GitCommandSuccess(_splitLines(result.value!));
  }

  Future<GitCommandResult<List<String>>> untrackedFiles(String repoPath) async {
    final result = await _runString(repoPath, const [
      'ls-files',
      '--others',
      '--exclude-standard',
    ]);

    if (result is GitCommandFailure<String>) {
      return GitCommandFailure<List<String>>(result.errorMessage);
    }

    return GitCommandSuccess(_splitLines(result.value!));
  }

  Future<GitCommandResult<FileStats>> fileStats(String repoPath) async {
    final result = await changedDiff(repoPath);

    if (result is GitCommandFailure<String>) {
      return GitCommandFailure<FileStats>(result.errorMessage);
    }

    return GitCommandSuccess(const DiffParser().fileStats(result.value!));
  }

  static Reliability reliabilityForBaselineStatus(String baselineStatus) {
    return baselineStatus.trim().isEmpty ? Reliability.high : Reliability.low;
  }

  Future<GitCommandResult<String>> _runString(
    String repoPath,
    List<String> arguments,
  ) async {
    try {
      final result = await Process.run(
        'git',
        arguments,
        workingDirectory: repoPath,
      );

      if (result.exitCode != 0) {
        return GitCommandFailure((result.stderr as String).trim());
      }

      return GitCommandSuccess(
        _trimTrailingLineEndings(result.stdout as String),
      );
    } on ProcessException catch (error) {
      return GitCommandFailure(error.message);
    } on FileSystemException catch (error) {
      return GitCommandFailure(error.message);
    }
  }
}

final class GitRepositoryException implements Exception {
  const GitRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class ProcessGitRepository implements GitRepository {
  const ProcessGitRepository({GitClient client = const GitClient()})
    : _client = client;

  final GitClient _client;

  @override
  Future<String> currentBranch({required String repoPath}) {
    return _value(_client.currentBranch(repoPath));
  }

  @override
  Future<String> headCommit({required String repoPath}) {
    return _value(_client.headCommit(repoPath));
  }

  @override
  Future<String> statusShort({required String repoPath}) {
    return _value(_client.statusShort(repoPath));
  }

  @override
  Future<String> changedDiff({required String repoPath}) {
    return _value(_client.changedDiff(repoPath));
  }

  @override
  Future<List<String>> changedFiles({required String repoPath}) {
    return _value(_client.changedFiles(repoPath));
  }

  @override
  Future<List<String>> untrackedFiles({required String repoPath}) {
    return _value(_client.untrackedFiles(repoPath));
  }

  @override
  Future<FileStats> fileStats({required String repoPath}) {
    return _value(_client.fileStats(repoPath));
  }

  static Future<T> _value<T>(Future<GitCommandResult<T>> future) async {
    final result = await future;

    if (result is GitCommandSuccess<T>) {
      return result.value;
    }

    throw GitRepositoryException(result.errorMessage);
  }
}

List<String> _splitLines(String value) {
  if (value.isEmpty) {
    return const [];
  }

  return value.split('\n').where((line) => line.isNotEmpty).toList();
}

String _trimTrailingLineEndings(String value) {
  return value.replaceFirst(RegExp(r'[\r\n]+$'), '');
}

bool _isUnbornHeadError(String message) {
  final normalized = message.toLowerCase();

  return normalized.contains('ambiguous argument') ||
      normalized.contains('needed a single revision') ||
      normalized.contains('unknown revision');
}
