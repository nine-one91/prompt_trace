final class FileStats {
  const FileStats({
    required this.added,
    required this.modified,
    required this.deleted,
  });

  final int added;
  final int modified;
  final int deleted;
}
