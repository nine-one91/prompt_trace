# PromptTrace Desktop

Flutter desktop shell for reviewing recorded PromptTrace sessions.

The app reads sessions from SQLite through `prompt_trace_storage`; the Hook CLI can write to the same database even when the app is closed.

## Run

Start the app with a local database path:

```bash
flutter run -d macos --dart-define=PROMPTTRACE_DB=/tmp/prompttrace.sqlite
```

Use the matching desktop target on Windows or Linux:

```bash
flutter run -d windows --dart-define=PROMPTTRACE_DB=C:\tmp\prompttrace.sqlite
flutter run -d linux --dart-define=PROMPTTRACE_DB=/tmp/prompttrace.sqlite
```

If `PROMPTTRACE_DB` is omitted, the shell still opens but the session list uses the empty state.

## Test

```bash
flutter test
flutter test test/e2e_session_render_test.dart
```

The E2E-style widget test seeds a temporary SQLite database and verifies that the session list and detail panes render the stored prompt, diff, review, and reliability values.

## Privacy

The desktop app reads local SQLite data only. Prompt text, Git diff data, review output, and reliability metadata remain local by default.
