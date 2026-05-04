import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:prompt_trace_storage/storage.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  group('PromptTraceDatabase schema', () {
    test('creates v1 schema for an in-memory database', () {
      final database = PromptTraceDatabase.openInMemory();
      addTearDown(database.close);

      _expectV1Schema(database.sqlite);
    });

    test('creates v1 schema for a file-backed database', () {
      final tempDir = Directory.systemTemp.createTempSync('prompt_trace_db_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final databasePath = p.join(tempDir.path, 'prompt_trace.sqlite');
      final database = PromptTraceDatabase.open(databasePath);
      addTearDown(database.close);

      expect(File(databasePath).existsSync(), isTrue);
      _expectV1Schema(database.sqlite);
    });

    test('creates parent directories for a file-backed database', () {
      final tempDir = Directory.systemTemp.createTempSync('prompt_trace_db_');
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final databasePath = p.join(
        tempDir.path,
        '.prompttrace',
        'prompttrace.sqlite',
      );
      expect(Directory(p.dirname(databasePath)).existsSync(), isFalse);

      final database = PromptTraceDatabase.open(databasePath);
      addTearDown(database.close);

      expect(Directory(p.dirname(databasePath)).existsSync(), isTrue);
      expect(File(databasePath).existsSync(), isTrue);
      _expectV1Schema(database.sqlite);
    });

    test('enables foreign keys for each opened connection', () {
      final database = PromptTraceDatabase.openInMemory();
      addTearDown(database.close);

      final enabled = database.sqlite.select('PRAGMA foreign_keys').single;

      expect(enabled['foreign_keys'], 1);
    });

    test('uses documented JSON defaults', () {
      final database = PromptTraceDatabase.openInMemory();
      addTearDown(database.close);

      final sessions = _tableInfo(database.sqlite, 'sessions');
      final results = _tableInfo(database.sqlite, 'results');
      final reviews = _tableInfo(database.sqlite, 'reviews');

      expect(_defaultValue(sessions, 'metadata_json'), "'{}'");
      expect(_defaultValue(results, 'changed_files_json'), "'[]'");
      expect(_defaultValue(results, 'untracked_files_json'), "'[]'");
      expect(_defaultValue(results, 'captured_commands_json'), "'[]'");
      expect(_defaultValue(reviews, 'findings_json'), "'[]'");
      expect(_defaultValue(reviews, 'missing_tests_json'), "'[]'");
      expect(_defaultValue(reviews, 'prompt_suggestions_json'), "'[]'");
    });
  });
}

void _expectV1Schema(Database sqlite) {
  expect(_columnNames(sqlite, 'sessions'), [
    'id',
    'provider',
    'model',
    'prompt',
    'repo_path',
    'branch',
    'started_at',
    'ended_at',
    'latency_ms',
    'status',
    'error_message',
    'baseline_commit',
    'baseline_status',
    'baseline_dirty',
    'metadata_json',
    'created_at',
    'updated_at',
  ]);
  expect(_columnNames(sqlite, 'results'), [
    'id',
    'session_id',
    'response_text',
    'input_tokens',
    'output_tokens',
    'final_status',
    'git_diff',
    'changed_files_json',
    'untracked_files_json',
    'file_stats_json',
    'captured_commands_json',
    'reliability',
    'created_at',
  ]);
  expect(_columnNames(sqlite, 'reviews'), [
    'id',
    'session_id',
    'requirement_score',
    'risk_level',
    'summary',
    'findings_json',
    'missing_tests_json',
    'prompt_suggestions_json',
    'reviewer',
    'review_status',
    'error_message',
    'created_at',
  ]);

  expect(_columnType(sqlite, 'sessions', 'started_at'), 'TEXT');
  expect(_columnType(sqlite, 'sessions', 'ended_at'), 'TEXT');
  expect(_columnType(sqlite, 'sessions', 'created_at'), 'TEXT');
  expect(_columnType(sqlite, 'results', 'created_at'), 'TEXT');
  expect(_columnType(sqlite, 'reviews', 'created_at'), 'TEXT');

  expect(_references(sqlite, 'results'), contains('session_id->sessions.id'));
  expect(_references(sqlite, 'reviews'), contains('session_id->sessions.id'));
}

List<Row> _tableInfo(Database sqlite, String table) {
  return sqlite.select('PRAGMA table_info($table)');
}

List<String> _columnNames(Database sqlite, String table) {
  return _tableInfo(
    sqlite,
    table,
  ).map((row) => row['name'] as String).toList(growable: false);
}

String _columnType(Database sqlite, String table, String column) {
  return _tableInfo(
        sqlite,
        table,
      ).singleWhere((row) => row['name'] == column)['type']
      as String;
}

Object? _defaultValue(List<Row> tableInfo, String column) {
  return tableInfo.singleWhere((row) => row['name'] == column)['dflt_value'];
}

List<String> _references(Database sqlite, String table) {
  return sqlite
      .select('PRAGMA foreign_key_list($table)')
      .map((row) => '${row['from']}->${row['table']}.${row['to']}')
      .toList(growable: false);
}
