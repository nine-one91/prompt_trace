import '../domain/file_stats.dart';

abstract interface class GitRepository {
  Future<String> currentBranch({required String repoPath});

  Future<String> headCommit({required String repoPath});

  Future<String> statusShort({required String repoPath});

  Future<String> changedDiff({required String repoPath});

  Future<List<String>> changedFiles({required String repoPath});

  Future<List<String>> untrackedFiles({required String repoPath});

  Future<FileStats> fileStats({required String repoPath});
}
