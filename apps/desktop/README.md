# PromptTrace Desktop

Flutter desktop shell for reviewing recorded PromptTrace sessions.

The app reads sessions from SQLite through `prompt_trace_storage`; the Hook CLI can write to the same database even when the app is closed.

## Run

Start the app:

```bash
flutter run -d macos
```

The default SQLite path is `<prompt_trace>/.prompttrace/prompttrace.sqlite`.
You can override it with `--dart-define=PROMPTTRACE_DB=/path/to/prompttrace.sqlite`.

Use the matching desktop target on Windows or Linux:

```bash
flutter run -d windows
flutter run -d linux
```

To install Claude Code capture, open Settings, set `Claude settings path` to the
target `.claude/settings.local.json`, then press `Install Claude Code Hook`.

## Test

```bash
flutter test
flutter test test/e2e_session_render_test.dart
```

The E2E-style widget test seeds a temporary SQLite database and verifies that the session list and detail panes render the stored prompt, diff, review, and reliability values.

## Privacy

The desktop app reads local SQLite data only. Prompt text, Git diff data, review output, and reliability metadata remain local by default.
