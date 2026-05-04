const promptTraceUsage = '''
PromptTrace Hook CLI

Usage:
  prompttrace --help
  prompttrace record --event <start|end> --db <path> --repo <path>

Commands:
  record    Read a Claude Code hook JSON payload from stdin and store it.

Options:
  --event   Hook event type: start or end.
  --db      SQLite database path.
  --repo    Git repository path.
''';

const recordUsage = '''
Usage:
  prompttrace record --event <start|end> --db <path> --repo <path>
''';
