import 'package:prompt_trace_git/git.dart';
import 'package:test/test.dart';

void main() {
  group('DiffParser', () {
    test('parses added, modified, deleted, and renamed file headers', () {
      const diff = '''
diff --git a/lib/existing.dart b/lib/existing.dart
index 1111111..2222222 100644
--- a/lib/existing.dart
+++ b/lib/existing.dart
@@ -1 +1 @@
-old
+new
diff --git a/lib/added.dart b/lib/added.dart
new file mode 100644
index 0000000..3333333
--- /dev/null
+++ b/lib/added.dart
@@ -0,0 +1 @@
+added
diff --git a/lib/deleted.dart b/lib/deleted.dart
deleted file mode 100644
index 4444444..0000000
--- a/lib/deleted.dart
+++ /dev/null
@@ -1 +0,0 @@
-deleted
diff --git a/lib/old_name.dart b/lib/new_name.dart
similarity index 90%
rename from lib/old_name.dart
rename to lib/new_name.dart
''';

      final parser = const DiffParser();
      final files = parser.changedFiles(diff);

      expect(files, [
        const DiffFile(
          path: 'lib/existing.dart',
          changeType: DiffChangeType.modified,
        ),
        const DiffFile(
          path: 'lib/added.dart',
          changeType: DiffChangeType.added,
        ),
        const DiffFile(
          path: 'lib/deleted.dart',
          changeType: DiffChangeType.deleted,
        ),
        const DiffFile(
          path: 'lib/new_name.dart',
          oldPath: 'lib/old_name.dart',
          changeType: DiffChangeType.renamed,
        ),
      ]);
    });

    test('counts added, modified, and deleted file stats', () {
      const diff = '''
diff --git a/lib/existing.dart b/lib/existing.dart
index 1111111..2222222 100644
--- a/lib/existing.dart
+++ b/lib/existing.dart
diff --git a/lib/added.dart b/lib/added.dart
new file mode 100644
--- /dev/null
+++ b/lib/added.dart
diff --git a/lib/deleted.dart b/lib/deleted.dart
deleted file mode 100644
--- a/lib/deleted.dart
+++ /dev/null
diff --git a/lib/old_name.dart b/lib/new_name.dart
similarity index 90%
rename from lib/old_name.dart
rename to lib/new_name.dart
''';

      final parser = const DiffParser();
      final stats = parser.fileStats(diff);

      expect(stats.added, 1);
      expect(stats.modified, 2);
      expect(stats.deleted, 1);
    });
  });
}
