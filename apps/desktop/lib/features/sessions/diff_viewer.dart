import 'package:flutter/material.dart';

import '../../theme/prompt_trace_theme.dart';

class DiffViewer extends StatefulWidget {
  const DiffViewer({
    required this.diffText,
    this.untrackedFiles = const <String>[],
    this.maxRenderableLines = 400,
    super.key,
  });

  final String diffText;
  final List<String> untrackedFiles;
  final int maxRenderableLines;

  @override
  State<DiffViewer> createState() => _DiffViewerState();
}

class _DiffViewerState extends State<DiffViewer> {
  late final ScrollController _verticalScrollController;

  @override
  void initState() {
    super.initState();
    _verticalScrollController = ScrollController();
  }

  @override
  void dispose() {
    _verticalScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final document = _DiffDocument.parse(widget.diffText);
    final isLargeDiff = document.totalLineCount > widget.maxRenderableLines;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: PromptTraceColors.bgSubtle,
        border: Border.all(color: PromptTraceColors.borderMuted),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Scrollbar(
        controller: _verticalScrollController,
        child: SingleChildScrollView(
          controller: _verticalScrollController,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 640),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.untrackedFiles.isNotEmpty)
                      _UntrackedFiles(files: widget.untrackedFiles),
                    if (document.files.isEmpty && !isLargeDiff)
                      const _EmptyDiff()
                    else if (isLargeDiff)
                      const _LargeDiffOmitted()
                    else
                      for (final file in document.files) _DiffFileSection(file),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UntrackedFiles extends StatelessWidget {
  const _UntrackedFiles({required this.files});

  final List<String> files;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Untracked Files',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          for (final file in files)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: SelectableText(
                file,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: PromptTraceColors.textSecondary,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          const Divider(height: 16, color: PromptTraceColors.borderMuted),
        ],
      ),
    );
  }
}

class _DiffFileSection extends StatelessWidget {
  const _DiffFileSection(this.file);

  final _ParsedDiffFile file;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: PromptTraceColors.bgSurface,
              border: Border(
                top: BorderSide(color: PromptTraceColors.borderMuted),
                bottom: BorderSide(color: PromptTraceColors.borderMuted),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SelectableText(
                file.path,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: PromptTraceColors.textPrimary,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          for (final line in file.lines) _DiffLineView(line),
        ],
      ),
    );
  }
}

class _DiffLineView extends StatelessWidget {
  const _DiffLineView(this.line);

  final _ParsedDiffLine line;

  @override
  Widget build(BuildContext context) {
    final background = switch (line.type) {
      _DiffLineType.added => PromptTraceColors.diffAddedBg,
      _DiffLineType.removed => PromptTraceColors.diffRemovedBg,
      _ => Colors.transparent,
    };
    final foreground = switch (line.type) {
      _DiffLineType.added => PromptTraceColors.diffAddedText,
      _DiffLineType.removed => PromptTraceColors.diffRemovedText,
      _DiffLineType.hunk => PromptTraceColors.info,
      _ => PromptTraceColors.textSecondary,
    };

    return DecoratedBox(
      key: line.key,
      decoration: BoxDecoration(color: background),
      child: SizedBox(
        height: 24,
        child: Row(
          children: [
            SizedBox(
              width: 52,
              child: Text(
                line.lineNumberLabel,
                textAlign: TextAlign.right,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: PromptTraceColors.textMuted,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(width: 12),
            SelectableText(
              line.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: foreground,
                fontSize: 13,
                height: 1.35,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDiff extends StatelessWidget {
  const _EmptyDiff();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        'No diff captured.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

class _LargeDiffOmitted extends StatelessWidget {
  const _LargeDiffOmitted();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        'Large diff omitted.',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: PromptTraceColors.warning,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

final class _DiffDocument {
  const _DiffDocument({required this.files, required this.totalLineCount});

  final List<_ParsedDiffFile> files;
  final int totalLineCount;

  static _DiffDocument parse(String diffText) {
    final lines = diffText.trim().isEmpty
        ? const <String>[]
        : diffText.trim().split('\n');
    final files = <_ParsedDiffFile>[];
    var index = 0;

    while (index < lines.length) {
      final line = lines[index];
      if (!line.startsWith('diff --git ')) {
        index += 1;
        continue;
      }

      final path = _parsePath(line);
      index += 1;
      final block = <String>[];
      while (index < lines.length && !lines[index].startsWith('diff --git ')) {
        block.add(lines[index]);
        index += 1;
      }
      files.add(_ParsedDiffFile(path: path, lines: _parseLines(block)));
    }

    return _DiffDocument(files: files, totalLineCount: lines.length);
  }

  static String _parsePath(String header) {
    final match = RegExp(r'^diff --git a/(.+) b/(.+)$').firstMatch(header);
    return match?.group(2) ?? header.replaceFirst('diff --git ', '');
  }

  static List<_ParsedDiffLine> _parseLines(List<String> block) {
    final parsed = <_ParsedDiffLine>[];
    var oldLine = 0;
    var newLine = 0;

    for (final text in block) {
      final hunk = RegExp(
        r'^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@',
      ).firstMatch(text);
      if (hunk != null) {
        oldLine = int.parse(hunk.group(1)!);
        newLine = int.parse(hunk.group(2)!);
        parsed.add(_ParsedDiffLine.hunk(text));
        continue;
      }

      if (text.startsWith('+++') || text.startsWith('---')) {
        continue;
      }

      if (text.startsWith('+')) {
        parsed.add(_ParsedDiffLine.added(text: text, lineNumber: newLine));
        newLine += 1;
        continue;
      }

      if (text.startsWith('-')) {
        parsed.add(_ParsedDiffLine.removed(text: text, lineNumber: oldLine));
        oldLine += 1;
        continue;
      }

      if (text.startsWith(' ')) {
        parsed.add(_ParsedDiffLine.context(text: text, lineNumber: newLine));
        oldLine += 1;
        newLine += 1;
        continue;
      }

      parsed.add(_ParsedDiffLine.metadata(text));
    }

    return parsed;
  }
}

final class _ParsedDiffFile {
  const _ParsedDiffFile({required this.path, required this.lines});

  final String path;
  final List<_ParsedDiffLine> lines;
}

enum _DiffLineType { added, removed, context, hunk, metadata }

final class _ParsedDiffLine {
  const _ParsedDiffLine._({
    required this.text,
    required this.type,
    this.lineNumber,
  });

  factory _ParsedDiffLine.added({
    required String text,
    required int lineNumber,
  }) {
    return _ParsedDiffLine._(
      text: text,
      type: _DiffLineType.added,
      lineNumber: lineNumber,
    );
  }

  factory _ParsedDiffLine.removed({
    required String text,
    required int lineNumber,
  }) {
    return _ParsedDiffLine._(
      text: text,
      type: _DiffLineType.removed,
      lineNumber: lineNumber,
    );
  }

  factory _ParsedDiffLine.context({
    required String text,
    required int lineNumber,
  }) {
    return _ParsedDiffLine._(
      text: text,
      type: _DiffLineType.context,
      lineNumber: lineNumber,
    );
  }

  factory _ParsedDiffLine.hunk(String text) {
    return _ParsedDiffLine._(text: text, type: _DiffLineType.hunk);
  }

  factory _ParsedDiffLine.metadata(String text) {
    return _ParsedDiffLine._(text: text, type: _DiffLineType.metadata);
  }

  final String text;
  final _DiffLineType type;
  final int? lineNumber;

  String get lineNumberLabel => lineNumber?.toString() ?? '';

  ValueKey<String>? get key {
    final lineNumber = this.lineNumber;
    return switch (type) {
      _DiffLineType.added when lineNumber != null => ValueKey(
        'diff-line-added-$lineNumber',
      ),
      _DiffLineType.removed when lineNumber != null => ValueKey(
        'diff-line-removed-$lineNumber',
      ),
      _ => null,
    };
  }
}
