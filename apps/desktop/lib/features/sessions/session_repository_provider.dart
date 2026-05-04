import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_storage/storage.dart';

final class SessionRepositoryProvider {
  const SessionRepositoryProvider();

  SessionRepositoryHandle open({required String databasePath}) {
    final database = PromptTraceDatabase.open(databasePath);

    return SessionRepositoryHandle(
      database: database,
      repository: SqliteSessionRepository(database),
    );
  }
}

final class SessionRepositoryHandle {
  const SessionRepositoryHandle({
    required this.database,
    required this.repository,
  });

  final PromptTraceDatabase database;
  final SessionRepository repository;

  void close() {
    database.close();
  }
}
