# PromptTrace Hook CLI

Dart executable called by Claude Code hooks to record PromptTrace sessions into SQLite. It is intentionally independent from the Flutter UI process, so it can keep recording while the desktop app is closed.

## Help

```bash
dart run bin/prompttrace.dart --help
```

Expected usage:

```text
prompttrace record --event <start|end> --db <path> --repo <path>
```

The CLI reads one JSON payload from stdin. `--event` supplies the standard PromptTrace event type, and `--repo` supplies the Git repository path.

For Claude Code hooks, `session_id` is the Claude conversation id. PromptTrace stores each user prompt turn as its own session by generating an internal turn id and preserving the original Claude id in session metadata. The turn correlation state is stored beside the SQLite file in `claude_turns.json`.

## Record A Start Event

```bash
printf '%s\n' '{
  "session_id": "session-001",
  "prompt": "Update the session list and add focused tests.",
  "model": "sonnet",
  "occurred_at": "2026-05-04T09:00:00.000Z"
}' | dart run bin/prompttrace.dart record \
  --event start \
  --db /tmp/prompttrace.sqlite \
  --repo /path/to/git/repo
```

Required start fields:

- `session_id`
- `prompt`

Optional start fields:

- `model`
- `occurred_at`

## Record An End Event

```bash
printf '%s\n' '{
  "session_id": "session-001",
  "status": "completed",
  "occurred_at": "2026-05-04T09:05:00.000Z"
}' | dart run bin/prompttrace.dart record \
  --event end \
  --db /tmp/prompttrace.sqlite \
  --repo /path/to/git/repo
```

Required end fields:

- `session_id`

Optional end fields:

- `status`: `completed`, `failed`, or `cancelled`
- `occurred_at`
- `error_message`

On end, the CLI stores final Git status, tracked diff text, changed files, untracked file names, review output, and reliability. Sessions that started from a dirty worktree are stored with low reliability.

## Test

```bash
dart test
dart test test/e2e_prompttrace_flow_test.dart
```

## Privacy

Prompt and Git diff data are written to the SQLite database path you provide with `--db`. The MVP Hook CLI does not send this data to an external service.
