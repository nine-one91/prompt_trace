import 'package:sqlite3/sqlite3.dart';

void migrateToSchemaV1(Database sqlite) {
  sqlite
    ..execute(_createSessionsTable)
    ..execute(_createResultsTable)
    ..execute(_createReviewsTable);

  _addColumnIfMissing(
    sqlite,
    table: 'results',
    column: 'response_text',
    definition: "TEXT NOT NULL DEFAULT ''",
  );
  _addColumnIfMissing(
    sqlite,
    table: 'results',
    column: 'input_tokens',
    definition: 'INTEGER NOT NULL DEFAULT 0',
  );
  _addColumnIfMissing(
    sqlite,
    table: 'results',
    column: 'output_tokens',
    definition: 'INTEGER NOT NULL DEFAULT 0',
  );

  sqlite.execute('PRAGMA user_version = 1');
}

const _createSessionsTable = '''
CREATE TABLE IF NOT EXISTS sessions (
  id TEXT PRIMARY KEY,
  provider TEXT NOT NULL,
  model TEXT NOT NULL DEFAULT 'unknown',
  prompt TEXT NOT NULL,
  repo_path TEXT NOT NULL,
  branch TEXT NOT NULL,
  started_at TEXT NOT NULL,
  ended_at TEXT,
  latency_ms INTEGER,
  status TEXT NOT NULL,
  error_message TEXT,
  baseline_commit TEXT NOT NULL,
  baseline_status TEXT NOT NULL DEFAULT '',
  baseline_dirty INTEGER NOT NULL CHECK (baseline_dirty IN (0, 1)),
  metadata_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
''';

const _createResultsTable = '''
CREATE TABLE IF NOT EXISTS results (
  id TEXT PRIMARY KEY,
  session_id TEXT NOT NULL,
  response_text TEXT NOT NULL DEFAULT '',
  input_tokens INTEGER NOT NULL DEFAULT 0,
  output_tokens INTEGER NOT NULL DEFAULT 0,
  final_status TEXT NOT NULL,
  git_diff TEXT NOT NULL,
  changed_files_json TEXT NOT NULL DEFAULT '[]',
  untracked_files_json TEXT NOT NULL DEFAULT '[]',
  file_stats_json TEXT NOT NULL DEFAULT '{}',
  captured_commands_json TEXT NOT NULL DEFAULT '[]',
  reliability TEXT NOT NULL,
  created_at TEXT NOT NULL,
  FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE
);
''';

void _addColumnIfMissing(
  Database sqlite, {
  required String table,
  required String column,
  required String definition,
}) {
  final columns = sqlite.select('PRAGMA table_info($table)');
  final hasColumn = columns.any((row) => row['name'] == column);
  if (hasColumn) {
    return;
  }

  sqlite.execute('ALTER TABLE $table ADD COLUMN $column $definition');
}

const _createReviewsTable = '''
CREATE TABLE IF NOT EXISTS reviews (
  id TEXT PRIMARY KEY,
  session_id TEXT NOT NULL,
  requirement_score INTEGER,
  risk_level TEXT,
  summary TEXT NOT NULL DEFAULT '',
  findings_json TEXT NOT NULL DEFAULT '[]',
  missing_tests_json TEXT NOT NULL DEFAULT '[]',
  prompt_suggestions_json TEXT NOT NULL DEFAULT '[]',
  reviewer TEXT NOT NULL DEFAULT 'unknown',
  review_status TEXT NOT NULL,
  error_message TEXT,
  created_at TEXT NOT NULL,
  FOREIGN KEY (session_id) REFERENCES sessions(id) ON DELETE CASCADE
);
''';
