import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import '../migrations/schema_v1.dart';

final class PromptTraceDatabase {
  PromptTraceDatabase._(this.sqlite);

  final Database sqlite;

  static PromptTraceDatabase open(String path) {
    File(path).parent.createSync(recursive: true);
    return _open(sqlite3.open(path));
  }

  static PromptTraceDatabase openInMemory() {
    return _open(sqlite3.openInMemory());
  }

  static PromptTraceDatabase _open(Database sqlite) {
    try {
      sqlite.execute('PRAGMA foreign_keys = ON');
      migrateToSchemaV1(sqlite);
      return PromptTraceDatabase._(sqlite);
    } catch (_) {
      sqlite.close();
      rethrow;
    }
  }

  void close() {
    sqlite.close();
  }
}
