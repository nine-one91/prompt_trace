import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_trace_core/core.dart';
import 'package:prompt_trace_desktop/features/sessions/session_list_controller.dart';
import 'package:prompt_trace_storage/storage.dart';

void main() {
  group('SessionListController', () {
    late PromptTraceDatabase database;
    late SqliteSessionRepository repository;
    late SessionListController controller;

    setUp(() {
      database = PromptTraceDatabase.openInMemory();
      repository = SqliteSessionRepository(database);
      controller = SessionListController(repository: repository);
    });

    tearDown(() {
      controller.dispose();
      database.close();
    });

    test('empty DB shows empty session list state', () async {
      await controller.load();

      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
      expect(controller.records, isEmpty);
      expect(controller.isEmpty, isTrue);
    });

    test('stored sessions appear sorted by startedAt descending', () async {
      await repository.saveSession(
        _session(id: 'old', startedAt: DateTime.utc(2026, 5, 4, 8)),
      );
      await repository.saveSession(
        _session(id: 'new', startedAt: DateTime.utc(2026, 5, 4, 10)),
      );

      await controller.load();

      expect(controller.records.map((record) => record.session.id), [
        'new',
        'old',
      ]);
      expect(controller.selectedSessionId, isNull);
    });
  });
}

Session _session({required String id, required DateTime startedAt}) {
  return Session(
    id: id,
    provider: 'claude-code',
    model: 'unknown',
    prompt: 'Prompt for $id',
    repoPath: '/workspace/prompt_trace',
    branch: 'main',
    startedAt: startedAt,
    baselineCommit: 'abc123',
    baselineStatus: '',
    baselineDirty: false,
  );
}
