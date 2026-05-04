# PromptTrace

PromptTrace records Claude Code hook sessions into a local SQLite database and shows the prompt, Git diff, review, and reliability state in a Flutter desktop app.

MVP scope is local-first:

- Flutter desktop app for the developer UI.
- Dart Hook CLI for Claude Code hook events.
- SQLite for local session storage.
- Diff-based rule review for prompt/result feedback.
- No web app, local web server, SaaS dashboard, or external upload path.

## Local Flow

Use one SQLite path for both the Hook CLI and the desktop app:

```bash
export PROMPTTRACE_DB=/tmp/prompttrace.sqlite
export PROMPTTRACE_REPO=/path/to/your/git/repo
```

Check the Hook CLI:

```bash
cd packages/hook_cli
dart run bin/prompttrace.dart --help
```

Record a start event:

```bash
cd packages/hook_cli
printf '%s\n' '{
  "session_id": "session-001",
  "prompt": "Update the session list and add focused tests.",
  "model": "sonnet",
  "occurred_at": "2026-05-04T09:00:00.000Z"
}' | dart run bin/prompttrace.dart record --event start --db "$PROMPTTRACE_DB" --repo "$PROMPTTRACE_REPO"
```

After making changes in the repo, record an end event:

```bash
cd packages/hook_cli
printf '%s\n' '{
  "session_id": "session-001",
  "status": "completed",
  "occurred_at": "2026-05-04T09:05:00.000Z"
}' | dart run bin/prompttrace.dart record --event end --db "$PROMPTTRACE_DB" --repo "$PROMPTTRACE_REPO"
```

Run the desktop app against the same database:

```bash
cd apps/desktop
flutter run -d macos --dart-define=PROMPTTRACE_DB="$PROMPTTRACE_DB"
```

Use `-d windows` or `-d linux` on those desktop targets.

## Verification

Run the focused MVP E2E checks:

```bash
cd packages/hook_cli
dart test test/e2e_prompttrace_flow_test.dart
```

```bash
cd apps/desktop
flutter test test/e2e_session_render_test.dart
```

Run broader checks from the repository root:

```bash
dart analyze
(cd packages/core && dart test)
(cd packages/storage && dart test)
(cd packages/git && dart test)
(cd packages/providers && dart test)
(cd packages/review && dart test)
(cd packages/hook_cli && dart test)
(cd apps/desktop && flutter test)
```

## Privacy

PromptTrace stores prompts, Git status, tracked diffs, untracked file names, and review output in the local SQLite database by default. The MVP does not send prompt or diff data to an external service unless an explicit future configuration adds that behavior.
