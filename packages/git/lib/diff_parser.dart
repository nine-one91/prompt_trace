import 'package:prompt_trace_core/core.dart';

enum DiffChangeType { added, modified, deleted, renamed }

final class DiffFile {
  const DiffFile({required this.path, required this.changeType, this.oldPath});

  final String path;
  final DiffChangeType changeType;
  final String? oldPath;

  @override
  bool operator ==(Object other) {
    return other is DiffFile &&
        other.path == path &&
        other.changeType == changeType &&
        other.oldPath == oldPath;
  }

  @override
  int get hashCode => Object.hash(path, changeType, oldPath);

  @override
  String toString() {
    return 'DiffFile(path: $path, changeType: $changeType, oldPath: $oldPath)';
  }
}

final class DiffParser {
  const DiffParser();

  List<DiffFile> changedFiles(String diff) {
    final files = <DiffFile>[];
    final lines = diff.split('\n');

    for (var index = 0; index < lines.length; index += 1) {
      final line = lines[index];
      if (!line.startsWith('diff --git ')) {
        continue;
      }

      final header = _DiffHeader.parse(line);
      if (header == null) {
        continue;
      }

      final block = _collectBlock(lines, index + 1);
      files.add(_parseFile(header, block));
    }

    return files;
  }

  FileStats fileStats(String diff) {
    var added = 0;
    var modified = 0;
    var deleted = 0;

    for (final file in changedFiles(diff)) {
      switch (file.changeType) {
        case DiffChangeType.added:
          added += 1;
        case DiffChangeType.modified:
        case DiffChangeType.renamed:
          modified += 1;
        case DiffChangeType.deleted:
          deleted += 1;
      }
    }

    return FileStats(added: added, modified: modified, deleted: deleted);
  }

  DiffFile _parseFile(_DiffHeader header, List<String> block) {
    final renameFrom = _valueAfterPrefix(block, 'rename from ');
    final renameTo = _valueAfterPrefix(block, 'rename to ');

    if (renameFrom != null && renameTo != null) {
      return DiffFile(
        path: renameTo,
        oldPath: renameFrom,
        changeType: DiffChangeType.renamed,
      );
    }

    if (block.any((line) => line == 'new file mode 100644')) {
      return DiffFile(path: header.newPath, changeType: DiffChangeType.added);
    }

    if (block.any((line) => line == 'deleted file mode 100644')) {
      return DiffFile(path: header.oldPath, changeType: DiffChangeType.deleted);
    }

    return DiffFile(path: header.newPath, changeType: DiffChangeType.modified);
  }
}

final class _DiffHeader {
  const _DiffHeader({required this.oldPath, required this.newPath});

  final String oldPath;
  final String newPath;

  static _DiffHeader? parse(String line) {
    final match = RegExp(r'^diff --git a/(.+) b/(.+)$').firstMatch(line);
    if (match == null) {
      return null;
    }

    return _DiffHeader(oldPath: match.group(1)!, newPath: match.group(2)!);
  }
}

List<String> _collectBlock(List<String> lines, int startIndex) {
  final block = <String>[];

  for (var index = startIndex; index < lines.length; index += 1) {
    final line = lines[index];
    if (line.startsWith('diff --git ')) {
      break;
    }

    block.add(line);
  }

  return block;
}

String? _valueAfterPrefix(List<String> lines, String prefix) {
  for (final line in lines) {
    if (line.startsWith(prefix)) {
      return line.substring(prefix.length);
    }
  }

  return null;
}
