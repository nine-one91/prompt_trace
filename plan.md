# PromptTrace MVP Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` or `superpowers:executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the PromptTrace MVP as a local-first Flutter desktop app plus Dart Hook CLI that records Claude Code prompt sessions, stores Git diff results in SQLite, and displays session review data.

**Architecture:** Keep the Flutter desktop app and Hook CLI separate. The Hook CLI writes Session/Result/Review records to SQLite even when the app is closed, and the app reads SQLite as the source of truth. Review must be diff-based, and review failure must never erase or block Session/Result persistence.

**Tech Stack:** Dart 3.11 workspace, Flutter desktop, SQLite via Dart `sqlite3`, Flutter native SQLite bundling via `sqlite3_flutter_libs`, Dart package monorepo, `dart test`, `flutter test`, `dart analyze`, `dart format`.

---

## Project Rules To Preserve

- Do not add a web app, local web server, or SaaS dashboard.
- Do not call the Flutter UI process from the Claude Code hook.
- Store prompts and Git diffs locally in SQLite by default.
- Preserve session records even if Git collection or review generation fails.
- Mark sessions started from a dirty worktree with `reliability = low`.
- Keep MVP review inputs limited to prompt, changed files, Git diff, baseline dirty state, and optional captured commands.
- Use TDD for every feature task: failing test first, minimal implementation second, verification third.
- Update `docs/ADR.md` before changing any accepted architecture decision.

## Current Repository State

- `apps/desktop/` already has a Flutter shell, dark theme, sidebar, empty session list, and widget test.
- `packages/core/` currently exports status/risk/reliability enums only.
- `packages/storage/`, `packages/git/`, `packages/review/`, and `packages/hook_cli/` are mostly package shells.
- `packages/providers/` has a minimal `ProviderAdapter` and `ClaudeCodeAdapter.providerId`.
- The next work should build a thin end-to-end vertical slice before polishing UI depth.

## Implementation Decisions Locked For This Plan

- `Session.id` is a stable string and is set from the provider hook session id. The Hook CLI is invoked as separate start/end processes, so end events must use the same id to update the existing Session row.
- If a Claude Code payload does not include a stable session id, the adapter returns an invalid-payload error instead of creating an unmatchable local session.
- Timestamps are stored in SQLite as UTC ISO-8601 text. Domain models expose `DateTime` values.
- JSON SQLite columns are encoded with `jsonEncode`; empty lists are stored as `[]`, and empty metadata maps are stored as `{}`.
- `ReviewFinding.severity` uses the existing `RiskLevel` enum (`low`, `medium`, `high`) to avoid a duplicate severity enum in MVP.
- `model` defaults to `unknown` only when provider metadata omits it.
- Storage tests must support both file-backed temp databases and in-memory `:memory:` databases.
- Flutter app tests must inject the DB path; production defaults can be added in Settings without hard-coding test paths.

## Work Sequence

### Task 0: Baseline Verification

**Files:**
- Read: `docs/prd.md`
- Read: `docs/ARCHITECTURE.md`
- Read: `docs/UI_GUIDE.md`
- Read: `docs/ADR.md`
- Read: `pubspec.yaml`

- [ ] **Step 1: Resolve workspace dependencies**

  Run:

  ```bash
  dart pub get
  ```

  Expected: dependency resolution completes for the workspace without version conflicts.

- [ ] **Step 2: Run current package tests**

  Run from each package:

  ```bash
  cd packages/core
  dart test
  ```

  ```bash
  cd packages/providers
  dart test
  ```

  Expected: existing tests pass.

- [ ] **Step 3: Run current Flutter widget test**

  Run:

  ```bash
  cd apps/desktop
  flutter test
  ```

  Expected: shell widget test passes.

- [ ] **Step 4: Run static analysis**

  Run:

  ```bash
  dart analyze
  ```

  Expected: no analysis errors.

- [ ] **Step 5: Commit only if verification changes files**

  Use this commit only when dependency files or generated metadata changed:

  ```bash
  git status --short
  git add pubspec.lock
  git commit -m "chore: verify workspace baseline"
  ```

  Expected: only baseline dependency metadata is staged. Do not use `git add .` in this repository.

### Task 1: Core Domain Contracts

**Files:**
- Create: `packages/core/lib/domain/session.dart`
- Create: `packages/core/lib/domain/session_result.dart`
- Create: `packages/core/lib/domain/review.dart`
- Create: `packages/core/lib/domain/review_finding.dart`
- Create: `packages/core/lib/domain/file_stats.dart`
- Create: `packages/core/lib/domain/captured_command.dart`
- Create: `packages/core/lib/domain/provider_event.dart`
- Create: `packages/core/lib/domain/session_record.dart`
- Create: `packages/core/lib/repositories/session_repository.dart`
- Create: `packages/core/lib/repositories/git_repository.dart`
- Create: `packages/core/lib/repositories/review_repository.dart`
- Modify: `packages/core/lib/core.dart`
- Test: `packages/core/test/domain_models_test.dart`

- [ ] **Step 1: Write failing model tests**

  Cover these assertions:

  ```text
  Session keeps prompt, provider, repoPath, branch, baselineCommit, baselineStatus, and baselineDirty.
  Session.id stores the stable provider hook session id used by start and end events.
  SessionResult derives reliability high when baselineDirty is false.
  SessionResult derives reliability low when baselineDirty is true.
  Review can represent pending, completed, and failed states.
  ReviewFinding stores RiskLevel severity, filePath, optional lineNumber, description, and recommendation.
  Provider events distinguish SessionStarted and SessionEnded and both carry the same sessionId field.
  SessionRecord combines one Session with optional SessionResult and optional Review for app list/detail queries.
  Repository interfaces expose storage, Git, and review boundaries without importing SQLite, Process, or Flutter APIs.
  ```

  Run:

  ```bash
  cd packages/core
  dart test test/domain_models_test.dart
  ```

  Expected before implementation: tests fail because the domain classes do not exist.

- [ ] **Step 2: Implement immutable domain classes**

  Use plain Dart classes with `final` fields and `const` constructors where possible. Keep JSON conversion out of core unless storage needs a boundary type.

- [ ] **Step 3: Export the new contracts**

  Update:

  ```dart
  // packages/core/lib/core.dart
  export 'domain/captured_command.dart';
  export 'domain/file_stats.dart';
  export 'domain/provider_event.dart';
  export 'domain/review.dart';
  export 'domain/review_finding.dart';
  export 'domain/session.dart';
  export 'domain/session_record.dart';
  export 'domain/session_result.dart';
  export 'repositories/git_repository.dart';
  export 'repositories/review_repository.dart';
  export 'repositories/session_repository.dart';
  ```

- [ ] **Step 4: Verify core**

  Run:

  ```bash
  cd packages/core
  dart test
  ```

  Expected: all core tests pass.

- [ ] **Step 5: Commit**

  ```bash
  git add packages/core
  git commit -m "feat: define core session domain models"
  ```

### Task 2: SQLite Schema, Migrations, And DAO

**Files:**
- Modify: `packages/storage/pubspec.yaml`
- Create: `packages/storage/lib/database/prompt_trace_database.dart`
- Create: `packages/storage/lib/migrations/schema_v1.dart`
- Create: `packages/storage/lib/dao/session_dao.dart`
- Create: `packages/storage/lib/dao/result_dao.dart`
- Create: `packages/storage/lib/dao/review_dao.dart`
- Modify: `packages/storage/lib/storage.dart`
- Test: `packages/storage/test/storage_schema_test.dart`
- Test: `packages/storage/test/session_dao_test.dart`

- [ ] **Step 1: Add SQLite dependencies**

  Run:

  ```bash
  cd packages/storage
  dart pub add sqlite3 path
  ```

  Expected: `packages/storage/pubspec.yaml` contains `sqlite3`, `path`, and the existing `prompt_trace_core` path dependency. Keep `packages/storage` independent from Flutter. Do not add `sqlite3_flutter_libs` here; the Flutter app owns native bundling.

- [ ] **Step 2: Write failing schema tests**

  Validate that a fresh DB creates these tables and columns:

  ```text
  sessions: id, provider, model, prompt, repo_path, branch, started_at, ended_at, latency_ms, status, error_message, baseline_commit, baseline_status, baseline_dirty, metadata_json, created_at, updated_at
  results: id, session_id, final_status, git_diff, changed_files_json, untracked_files_json, file_stats_json, captured_commands_json, reliability, created_at
  reviews: id, session_id, requirement_score, risk_level, summary, findings_json, missing_tests_json, prompt_suggestions_json, reviewer, review_status, error_message, created_at
  ```

  Also validate:

  ```text
  results.session_id references sessions.id
  reviews.session_id references sessions.id
  created_at, started_at, ended_at store UTC ISO-8601 text
  metadata_json defaults to {}
  JSON list columns default to []
  ```

  Run:

  ```bash
  cd packages/storage
  dart test test/storage_schema_test.dart
  ```

  Expected before implementation: tests fail because schema creation is not implemented.

- [ ] **Step 3: Implement migration v1**

  Create tables using SQL migrations owned by `packages/storage`. Enable `PRAGMA foreign_keys = ON` for every opened database connection. Store list fields as JSON strings to match the documented data model.

- [ ] **Step 4: Write failing DAO tests**

  Cover:

  ```text
  insert running Session
  update Session to completed with endedAt and latencyMs
  insert Result without requiring Review
  insert failed Review with errorMessage
  query recent sessions with optional result and review data
  ```

- [ ] **Step 5: Implement DAOs**

  Keep mapping between SQLite rows and core domain models inside `packages/storage`; do not duplicate domain classes.

- [ ] **Step 6: Verify storage**

  Run:

  ```bash
  cd packages/storage
  dart test
  ```

  Expected: schema and DAO tests pass.

- [ ] **Step 7: Commit**

  ```bash
  git add packages/storage
  git commit -m "feat: add sqlite storage schema and dao"
  ```

### Task 3: Git Collection Package

**Files:**
- Modify: `packages/git/pubspec.yaml`
- Modify: `packages/git/lib/git_client.dart`
- Modify: `packages/git/lib/diff_parser.dart`
- Modify: `packages/git/lib/git.dart`
- Test: `packages/git/test/git_client_test.dart`
- Test: `packages/git/test/diff_parser_test.dart`

- [ ] **Step 1: Write failing Git client tests**

  Add this dependency to `packages/git/pubspec.yaml` before writing tests that reference `Reliability`:

  ```yaml
  dependencies:
    prompt_trace_core:
      path: ../core
  ```

  Use temporary Git repositories to verify:

  ```text
  current HEAD commit is collected with git rev-parse HEAD
  branch is collected with git branch --show-current
  status is collected with git status --short
  tracked diff is collected with git diff
  untracked files are listed separately
  dirty baseline maps to Reliability.low
  clean baseline maps to Reliability.high
  ```

- [ ] **Step 2: Implement process-backed GitClient**

  Use `Process.run` with an explicit working directory. Return typed success/failure values rather than throwing through collector boundaries.

- [ ] **Step 3: Write failing diff parser tests**

  Cover added, modified, deleted, and renamed file headers from unified diff output. Cover file stats counts for added, modified, and deleted files.

- [ ] **Step 4: Implement diff parsing**

  Keep parsing limited to file names and basic file stats for MVP. Do not attempt full semantic code analysis.

- [ ] **Step 5: Verify git package**

  Run:

  ```bash
  cd packages/git
  dart test
  ```

  Expected: Git collection and diff parser tests pass.

- [ ] **Step 6: Commit**

  ```bash
  git add packages/git
  git commit -m "feat: collect git baseline and diff data"
  ```

### Task 4: Provider Adapter And Hook Payload Parsing

**Files:**
- Modify: `packages/providers/pubspec.yaml`
- Modify: `packages/providers/lib/src/provider_adapter.dart`
- Modify: `packages/providers/lib/src/claude_code_adapter.dart`
- Modify: `packages/providers/lib/providers.dart`
- Create: `packages/providers/test/fixtures/claude_session_started.json`
- Create: `packages/providers/test/fixtures/claude_session_ended.json`
- Modify: `packages/providers/test/providers_test.dart`
- Modify: `packages/hook_cli/pubspec.yaml`
- Modify: `packages/hook_cli/lib/hook_event_reader.dart`
- Test: `packages/hook_cli/test/hook_event_reader_test.dart`

- [ ] **Step 1: Lock fixture payloads**

  Store representative Claude Code hook start/end payloads as JSON fixtures. Each fixture must include the same stable `session_id`, and the start fixture must include `prompt` and `repo_path`.

  Minimum fixture shape:

  ```json
  {
    "session_id": "claude-session-001",
    "event": "start",
    "prompt": "Add a focused widget test for the empty session list.",
    "repo_path": "/tmp/prompttrace-fixture",
    "model": "unknown",
    "metadata": {
      "provider_raw_event_name": "fixture-start"
    }
  }
  ```

  Preserve raw metadata fields even when the standard event ignores them. If current Claude Code hook docs use different field names, update the adapter mapping and fixture field names together before implementation.

- [ ] **Step 2: Write failing provider adapter tests**

  Validate:

  ```text
  start payload becomes SessionStarted
  end payload becomes SessionEnded
  both converted events expose sessionId = claude-session-001
  missing model becomes model = unknown
  providerId remains claude-code
  raw metadata is preserved as JSON
  malformed payload returns a readable adapter error
  missing session_id returns an invalid-payload error
  ```

- [ ] **Step 3: Implement adapter conversion**

  Convert provider-specific JSON into core `SessionStarted` and `SessionEnded` events. Keep collector code unaware of Claude-specific field names.

- [ ] **Step 4: Write failing stdin reader tests**

  Add `test` to `packages/hook_cli/pubspec.yaml` before creating CLI package tests:

  ```yaml
  dev_dependencies:
    lints: ^6.0.0
    test: ^1.25.15
  ```

  Validate that `HookEventReader` reads JSON from stdin/file input and reports invalid JSON with a non-zero CLI-safe error.

- [ ] **Step 5: Implement hook event reader**

  Keep CLI parsing in `packages/hook_cli`; keep provider normalization in `packages/providers`.

- [ ] **Step 6: Verify providers and hook reader**

  Run:

  ```bash
  cd packages/providers
  dart test
  ```

  ```bash
  cd packages/hook_cli
  dart test
  ```

  Expected: adapter and reader tests pass.

- [ ] **Step 7: Commit**

  ```bash
  git add packages/providers packages/hook_cli
  git commit -m "feat: parse claude code hook events"
  ```

### Task 5: Local Collector Use Cases

**Files:**
- Create: `packages/core/lib/use_cases/session_collector.dart`
- Modify: `packages/core/lib/core.dart`
- Modify: `packages/git/lib/git_client.dart`
- Modify: `packages/git/lib/git.dart`
- Test: `packages/core/test/session_collector_test.dart`
- Test: `packages/git/test/git_repository_test.dart`
- Modify: `packages/storage/lib/storage.dart`

- [ ] **Step 1: Write failing collector tests with fakes**

  Cover:

  ```text
  start event creates a running Session with baseline Git data
  end event updates Session and writes Result
  review failure writes failed Review and keeps Session/Result
  Git final collection failure keeps Session, stores an errorMessage prefixed with "Git collection failed:", and does not create Result
  dirty baseline creates Result.reliability = low
  clean baseline creates Result.reliability = high
  ```

- [ ] **Step 2: Confirm repository interfaces from Task 1**

  Keep use cases in `packages/core`; keep SQLite and process execution implementations in package-specific layers. `SessionCollector` should depend only on `SessionRepository`, `GitRepository`, and `ReviewRepository`.

- [ ] **Step 3: Implement SessionCollector**

  The collector should orchestrate provider events, Git collection, storage, and review without depending on Flutter.

- [ ] **Step 4: Wire package implementations to core repositories**

  Expose storage repository implementations from `packages/storage` so CLI and app can share them. Expose a process-backed Git repository implementation from `packages/git`.

- [ ] **Step 5: Verify collector**

  Run:

  ```bash
  cd packages/core
  dart test
  ```

  ```bash
  cd packages/storage
  dart test
  ```

  ```bash
  cd packages/git
  dart test test/git_repository_test.dart
  ```

  Expected: collector and repository mapping tests pass.

- [ ] **Step 6: Commit**

  ```bash
  git add packages/core packages/storage packages/git
  git commit -m "feat: add session collector use case"
  ```

### Task 6: Deterministic Review Engine

**Files:**
- Modify: `packages/review/lib/src/rule_checks.dart`
- Modify: `packages/review/lib/src/prompt_suggestions.dart`
- Modify: `packages/review/lib/src/review_engine.dart`
- Create: `packages/review/lib/src/rule_based_review_repository.dart`
- Modify: `packages/review/lib/review.dart`
- Test: `packages/review/test/rule_checks_test.dart`
- Test: `packages/review/test/prompt_suggestions_test.dart`
- Test: `packages/review/test/review_engine_test.dart`

- [ ] **Step 1: Write failing rule-check tests**

  Cover:

  ```text
  changed production files without test files produces missingTests
  auth, payment, deletion, migration, and env changes raise risk signals
  large diff raises risk signal
  package/dependency changes raise risk signal
  dirty baseline adds a low-reliability warning finding
  ```

- [ ] **Step 2: Implement rule checks**

  Return core `ReviewFinding` objects plus missing test strings. Keep checks deterministic and diff-based.

- [ ] **Step 3: Write failing prompt suggestion tests**

  Cover vague prompt, broad scope, missing verification criteria, missing file/module target, and missing completion criteria.

- [ ] **Step 4: Implement prompt suggestions**

  Generate concise suggestions without external network calls. Do not transmit prompt or diff outside the machine.

- [ ] **Step 5: Implement ReviewEngine composition and repository adapter**

  Produce `requirementScore`, `riskLevel`, `summary`, `findings`, `missingTests`, and `promptSuggestions` from prompt, changed files, diff, baseline dirty state, and optional commands.

  Expose a `RuleBasedReviewRepository` that implements the core `ReviewRepository` interface without external network calls.

- [ ] **Step 6: Verify review package**

  Run:

  ```bash
  cd packages/review
  dart test
  ```

  Expected: rule checks, suggestions, and review engine tests pass.

- [ ] **Step 7: Commit**

  ```bash
  git add packages/review
  git commit -m "feat: add diff based review engine"
  ```

### Task 7: Hook CLI Vertical Slice

**Files:**
- Modify: `packages/hook_cli/bin/prompttrace.dart`
- Create: `packages/hook_cli/lib/commands/record_command.dart`
- Modify: `packages/hook_cli/lib/commands/usage.dart`
- Modify: `packages/hook_cli/pubspec.yaml`
- Test: `packages/hook_cli/test/record_command_test.dart`
- Test: `packages/hook_cli/test/cli_integration_test.dart`

- [ ] **Step 1: Define CLI contract tests**

  Support these command shapes:

  ```bash
  dart run bin/prompttrace.dart --help
  dart run bin/prompttrace.dart record --event start --db /tmp/prompttrace.db --repo /path/to/repo
  dart run bin/prompttrace.dart record --event end --db /tmp/prompttrace.db --repo /path/to/repo
  ```

  Payload JSON is read from stdin by default. The start and end payloads must carry the same `session_id`, because the CLI process cannot keep in-memory state across hook invocations.

- [ ] **Step 2: Write failing integration test**

  Use a temp Git repo and temp SQLite DB. Assert that start creates a Session row and end writes Result and Review rows even when the Flutter app is not running.

- [ ] **Step 3: Implement command routing**

  Keep exit codes predictable:

  ```text
  0 success
  1 invalid arguments or invalid payload
  2 storage failure
  3 git collection failure after session creation
  ```

- [ ] **Step 4: Wire ProviderAdapter, SessionCollector, GitClient, Storage, and ReviewEngine**

  The CLI should be the only process called by hooks. It must not import Flutter.

- [ ] **Step 5: Verify Hook CLI**

  Run:

  ```bash
  cd packages/hook_cli
  dart run bin/prompttrace.dart --help
  ```

  Expected: usage output lists `record`, `--event`, `--db`, and `--repo`.

  Run:

  ```bash
  cd packages/hook_cli
  dart test
  ```

  Expected: command and integration tests pass.

- [ ] **Step 6: Commit**

  ```bash
  git add packages/hook_cli
  git commit -m "feat: record sessions from hook cli"
  ```

### Task 8: Desktop Data Read Flow

**Files:**
- Modify: `apps/desktop/pubspec.yaml`
- Create: `apps/desktop/lib/features/sessions/session_repository_provider.dart`
- Create: `apps/desktop/lib/features/sessions/session_list_controller.dart`
- Create: `apps/desktop/lib/features/sessions/session_detail_controller.dart`
- Create: `apps/desktop/test/session_list_controller_test.dart`
- Create: `apps/desktop/test/session_detail_controller_test.dart`

- [ ] **Step 1: Add app dependencies**

  Run:

  ```bash
  cd apps/desktop
  flutter pub add prompt_trace_core --path ../../packages/core
  flutter pub add prompt_trace_storage --path ../../packages/storage
  flutter pub add sqlite3_flutter_libs
  ```

  Expected: the desktop app reads through `prompt_trace_storage`; `sqlite3_flutter_libs` supplies native SQLite libraries for Flutter desktop.

- [ ] **Step 2: Write failing controller tests**

  Cover:

  ```text
  empty DB shows empty session list state
  stored sessions appear sorted by startedAt descending
  selecting a session loads prompt, result, metadata, review, and suggestions
  review failed state still exposes prompt and diff
  low reliability state is preserved for UI
  ```

- [ ] **Step 3: Implement controllers**

  Keep SQLite as source of truth. UI state should only track selected session, selected tab, filters, and loading/error state.

- [ ] **Step 4: Verify app unit/widget support**

  Run:

  ```bash
  cd apps/desktop
  flutter test
  ```

  Expected: controller tests and existing shell test pass.

- [ ] **Step 5: Commit**

  ```bash
  git add apps/desktop
  git commit -m "feat: load sessions from sqlite in desktop app"
  ```

### Task 9: Session List UI

**Files:**
- Modify: `apps/desktop/lib/shell/prompt_trace_shell.dart`
- Create: `apps/desktop/lib/features/sessions/session_list_view.dart`
- Create: `apps/desktop/lib/features/sessions/session_row.dart`
- Create: `apps/desktop/lib/features/sessions/risk_badge.dart`
- Create: `apps/desktop/lib/features/sessions/reliability_indicator.dart`
- Modify: `apps/desktop/lib/theme/prompt_trace_theme.dart`
- Modify: `apps/desktop/test/widget_test.dart`
- Create: `apps/desktop/test/session_list_view_test.dart`

- [ ] **Step 1: Write failing widget tests**

  Cover:

  ```text
  session row displays time, provider/model, prompt summary, changed file count, latency, risk, review status, reliability
  hover/focus/selected states do not change row height
  dirty baseline displays Low confidence text
  empty state remains available when no rows exist
  ```

- [ ] **Step 2: Implement dense list UI**

  Use table-like rows rather than cards. Keep row height stable and match `docs/UI_GUIDE.md`.

- [ ] **Step 3: Extend theme tokens**

  Add semantic colors for risk, warning, error, diff added, and diff removed as documented.

- [ ] **Step 4: Verify session list UI**

  Run:

  ```bash
  cd apps/desktop
  flutter test test/session_list_view_test.dart
  ```

  Expected: widget tests pass.

- [ ] **Step 5: Commit**

  ```bash
  git add apps/desktop
  git commit -m "feat: render desktop session list"
  ```

### Task 10: Session Detail, Diff, Review, And Suggestions UI

**Files:**
- Create: `apps/desktop/lib/features/sessions/session_detail_view.dart`
- Create: `apps/desktop/lib/features/sessions/prompt_panel.dart`
- Create: `apps/desktop/lib/features/sessions/result_panel.dart`
- Create: `apps/desktop/lib/features/sessions/diff_viewer.dart`
- Create: `apps/desktop/lib/features/review/review_panel.dart`
- Create: `apps/desktop/lib/features/review/prompt_suggestions_panel.dart`
- Modify: `apps/desktop/lib/shell/prompt_trace_shell.dart`
- Test: `apps/desktop/test/session_detail_view_test.dart`
- Test: `apps/desktop/test/diff_viewer_test.dart`

- [ ] **Step 1: Write failing detail widget tests**

  Cover:

  ```text
  prompt panel shows full original prompt
  result panel shows changed files and untracked files
  diff viewer distinguishes added and removed lines
  metadata panel shows model, latency, branch, baseline state, file counts, and reliability
  review panel shows score, risk, findings, and missing tests
  prompt suggestions panel shows original prompt and improved prompt
  review failed state shows failure message while prompt and diff remain visible
  ```

- [ ] **Step 2: Implement detail panels**

  Use split view on wide windows and tabbed detail sections on narrow windows. Keep text selectable in prompt and diff areas.

- [ ] **Step 3: Implement diff viewer MVP**

  Provide file-level sections, added/removed line colors, fixed-width line number gutter, long diff scrolling, and large diff omitted state.

- [ ] **Step 4: Verify detail UI**

  Run:

  ```bash
  cd apps/desktop
  flutter test test/session_detail_view_test.dart
  ```

  ```bash
  cd apps/desktop
  flutter test test/diff_viewer_test.dart
  ```

  Expected: detail and diff widget tests pass.

- [ ] **Step 5: Commit**

  ```bash
  git add apps/desktop
  git commit -m "feat: render session detail and review panels"
  ```

### Task 11: Settings And Hook Installation Status

**Files:**
- Create: `apps/desktop/lib/features/settings/settings_view.dart`
- Create: `apps/desktop/lib/features/settings/hook_status_controller.dart`
- Create: `apps/desktop/lib/features/settings/hook_status.dart`
- Modify: `apps/desktop/lib/shell/prompt_trace_shell.dart`
- Test: `apps/desktop/test/settings_view_test.dart`
- Test: `apps/desktop/test/hook_status_controller_test.dart`

- [ ] **Step 1: Write failing settings tests**

  Cover:

  ```text
  settings shows Claude Code hook installation status
  settings shows Hook CLI path
  settings shows SQLite DB path
  settings shows review engine configuration
  external LLM API usage is disabled unless explicitly configured
  ```

- [ ] **Step 2: Implement settings screen**

  Use form sections and dividers rather than marketing cards. Keep hook installation status observable without requiring a running capture session.

- [ ] **Step 3: Implement hook status checks**

  Detect the configured Hook CLI path and whether the expected Claude Code hook entry points to it. Keep install/write operations explicit user actions.

- [ ] **Step 4: Verify settings**

  Run:

  ```bash
  cd apps/desktop
  flutter test test/settings_view_test.dart
  ```

  Expected: settings widget tests pass.

- [ ] **Step 5: Commit**

  ```bash
  git add apps/desktop
  git commit -m "feat: show hook status in settings"
  ```

### Task 12: End-To-End MVP Integration

**Files:**
- Create: `packages/hook_cli/test/e2e_prompttrace_flow_test.dart`
- Create: `apps/desktop/test/e2e_session_render_test.dart`
- Create: `README.md`
- Modify: `apps/desktop/README.md`
- Modify: `packages/hook_cli/README.md`

- [ ] **Step 1: Write failing CLI-to-DB E2E test**

  Use a temp Git repo. Run a start event, change a tracked file, create an untracked file, run an end event, and assert:

  ```text
  one Session row exists
  one Result row exists
  changedFilesJson includes tracked changed file
  untrackedFilesJson includes untracked file
  Review row exists
  reliability is high for clean baseline
  ```

- [ ] **Step 2: Write dirty baseline E2E test**

  Start with existing uncommitted changes and assert:

  ```text
  baselineDirty is true
  Result.reliability is low
  app-facing query exposes low confidence text data
  ```

- [ ] **Step 3: Write desktop render E2E-style widget test**

  Seed a temp SQLite DB, launch the app widget with that DB path, and assert the session list and detail panes show stored prompt, diff, review, and reliability values.

- [ ] **Step 4: Make integration tests pass**

  Fix only wiring issues surfaced by the tests. Do not add new architecture paths during this task.

- [ ] **Step 5: Update local usage docs**

  Document:

  ```text
  how to run Hook CLI --help
  how to record start/end payloads against a local DB
  how to run the Flutter desktop app
  how to run all tests and analysis
  MVP privacy note: prompt and diff are stored locally by default
  ```

- [ ] **Step 6: Verify end-to-end flow**

  Run:

  ```bash
  cd packages/hook_cli
  dart test test/e2e_prompttrace_flow_test.dart
  ```

  ```bash
  cd apps/desktop
  flutter test test/e2e_session_render_test.dart
  ```

  Expected: E2E tests pass.

- [ ] **Step 7: Commit**

  ```bash
  git add packages/hook_cli apps/desktop README.md
  git commit -m "test: cover prompttrace mvp flow"
  ```

### Task 13: Final Verification And MVP Acceptance

**Files:**
- Modify only files needed to fix verification failures.

- [ ] **Step 1: Format all Dart and Flutter code**

  Run:

  ```bash
  dart format .
  ```

  Expected: formatter completes.

- [ ] **Step 2: Run package tests**

  Run:

  ```bash
  cd packages/core
  dart test
  ```

  ```bash
  cd packages/storage
  dart test
  ```

  ```bash
  cd packages/git
  dart test
  ```

  ```bash
  cd packages/providers
  dart test
  ```

  ```bash
  cd packages/review
  dart test
  ```

  ```bash
  cd packages/hook_cli
  dart test
  ```

  Expected: all package tests pass.

- [ ] **Step 3: Run Flutter tests**

  Run:

  ```bash
  cd apps/desktop
  flutter test
  ```

  Expected: all Flutter tests pass.

- [ ] **Step 4: Run static analysis**

  Run:

  ```bash
  dart analyze
  ```

  Expected: no analysis errors.

- [ ] **Step 5: Verify Hook CLI manually**

  Run:

  ```bash
  cd packages/hook_cli
  dart run bin/prompttrace.dart --help
  ```

  Expected: help text shows the record command and required flags.

- [ ] **Step 6: Verify Flutter desktop launch**

  Run on macOS:

  ```bash
  cd apps/desktop
  flutter run -d macos
  ```

  Expected: the app opens to the Sessions screen, shows session rows from SQLite when available, and keeps the documented split layout.

- [ ] **Step 7: Commit final verification fixes**

  Run:

  ```bash
  git status --short
  ```

  Expected: if Task 13 made no file changes, skip the commit. If verification fixes changed files, stage only those explicit files and commit with:

  ```bash
  git commit -m "chore: finalize prompttrace mvp verification"
  ```

## Definition Of Done

- Hook CLI can record start and end events into SQLite without the Flutter app running.
- Session records are preserved when review fails.
- Clean baseline sessions produce high reliability.
- Dirty baseline sessions produce low reliability and visible UI warning data.
- Desktop app opens to Sessions, lists stored sessions, and renders prompt, result, metadata, review, and prompt suggestions.
- Review is diff-based and does not perform whole-codebase analysis.
- No web app, local server, remote sync, or automatic external transmission has been introduced.
- `dart format .`, `dart analyze`, package tests, and Flutter tests pass.
