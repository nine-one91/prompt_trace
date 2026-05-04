final class CapturedCommand {
  const CapturedCommand({
    required this.command,
    this.exitCode,
    this.stdout,
    this.stderr,
    this.startedAt,
    this.endedAt,
  });

  final String command;
  final int? exitCode;
  final String? stdout;
  final String? stderr;
  final DateTime? startedAt;
  final DateTime? endedAt;
}
