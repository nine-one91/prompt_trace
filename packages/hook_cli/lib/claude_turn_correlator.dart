import 'dart:convert';
import 'dart:io';

final class ClaudeTurnCorrelator {
  const ClaudeTurnCorrelator();

  Future<Map<String, Object?>> correlate({
    required Map<String, Object?> payload,
    required String event,
    required String dbPath,
    required String repoPath,
  }) async {
    final claudeSessionId = _stringValue(payload['session_id']);
    if (claudeSessionId == null) {
      return payload;
    }

    final stateFile = File('${File(dbPath).parent.path}/claude_turns.json');
    final state = await _readState(stateFile);
    final key = _stateKey(
      payload: payload,
      claudeSessionId: claudeSessionId,
      repoPath: repoPath,
    );
    final existing = state[key];

    final turnId = switch (event) {
      'start' => _turnIdForStart(
        state: state,
        key: key,
        payload: payload,
        claudeSessionId: claudeSessionId,
        existing: existing,
      ),
      'end' => existing?.currentTurnId,
      _ => null,
    };
    if (turnId == null) {
      return payload;
    }

    if (event == 'end' && existing != null) {
      state[key] = existing.copyWith(ended: true);
      await _writeState(stateFile, state);
    } else if (event == 'start') {
      await _writeState(stateFile, state);
    }

    return {
      ...payload,
      'session_id': turnId,
      'claude_session_id': claudeSessionId,
      'prompttrace_turn_id': turnId,
      if (existing?.startedAt != null)
        'prompttrace_started_at': existing!.startedAt,
    };
  }

  String _turnIdForStart({
    required Map<String, _TurnState> state,
    required String key,
    required Map<String, Object?> payload,
    required String claudeSessionId,
    required _TurnState? existing,
  }) {
    final fingerprint = _startFingerprint(payload);
    if (existing != null &&
        existing.startFingerprint == fingerprint &&
        (!existing.ended || _stringValue(payload['occurred_at']) != null)) {
      return existing.currentTurnId;
    }

    final nextTurnIndex = existing?.nextTurnIndex ?? 1;
    final turnId = '$claudeSessionId:$nextTurnIndex';
    state[key] = _TurnState(
      currentTurnId: turnId,
      nextTurnIndex: nextTurnIndex + 1,
      startFingerprint: fingerprint,
      ended: false,
      startedAt: _stringValue(payload['occurred_at']),
    );

    return turnId;
  }

  Future<Map<String, _TurnState>> _readState(File file) async {
    if (!await file.exists()) {
      return <String, _TurnState>{};
    }

    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<Object?, Object?>) {
        return <String, _TurnState>{};
      }

      final state = <String, _TurnState>{};
      for (final MapEntry(:key, :value) in decoded.entries) {
        final turnState = _TurnState.fromJson(value);
        if (key is String && turnState != null) {
          state[key] = turnState;
        }
      }

      return state;
    } on FormatException {
      return <String, _TurnState>{};
    }
  }

  Future<void> _writeState(File file, Map<String, _TurnState> state) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(
      const JsonEncoder.withIndent(
        '  ',
      ).convert(state.map((key, value) => MapEntry(key, value.toJson()))),
    );
  }

  String _stateKey({
    required Map<String, Object?> payload,
    required String claudeSessionId,
    required String repoPath,
  }) {
    final transcriptPath = _stringValue(payload['transcript_path']) ?? '';

    return '$claudeSessionId|$transcriptPath|$repoPath';
  }
}

String? _stringValue(Object? value) {
  if (value is String && value.isNotEmpty) {
    return value;
  }

  return null;
}

String _startFingerprint(Map<String, Object?> payload) {
  final occurredAt = _stringValue(payload['occurred_at']);
  if (occurredAt != null) {
    return 'occurred_at:$occurredAt';
  }

  return 'prompt:${_stringValue(payload['prompt']) ?? ''}';
}

final class _TurnState {
  const _TurnState({
    required this.currentTurnId,
    required this.nextTurnIndex,
    required this.startFingerprint,
    required this.ended,
    this.startedAt,
  });

  final String currentTurnId;
  final int nextTurnIndex;
  final String startFingerprint;
  final bool ended;
  final String? startedAt;

  _TurnState copyWith({bool? ended}) {
    return _TurnState(
      currentTurnId: currentTurnId,
      nextTurnIndex: nextTurnIndex,
      startFingerprint: startFingerprint,
      ended: ended ?? this.ended,
      startedAt: startedAt,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'current_turn_id': currentTurnId,
      'next_turn_index': nextTurnIndex,
      'start_fingerprint': startFingerprint,
      'ended': ended,
      'started_at': startedAt,
    };
  }

  static _TurnState? fromJson(Object? value) {
    if (value is String) {
      return _TurnState(
        currentTurnId: value,
        nextTurnIndex: 2,
        startFingerprint: '',
        ended: false,
        startedAt: null,
      );
    }

    if (value is! Map<Object?, Object?>) {
      return null;
    }

    final currentTurnId = _stringValue(value['current_turn_id']);
    final nextTurnIndex = value['next_turn_index'];
    final startFingerprint = _stringValue(value['start_fingerprint']);
    final ended = value['ended'];
    final startedAt = _stringValue(value['started_at']);

    if (currentTurnId == null ||
        nextTurnIndex is! int ||
        startFingerprint == null ||
        ended is! bool) {
      return null;
    }

    return _TurnState(
      currentTurnId: currentTurnId,
      nextTurnIndex: nextTurnIndex,
      startFingerprint: startFingerprint,
      ended: ended,
      startedAt: startedAt,
    );
  }
}
