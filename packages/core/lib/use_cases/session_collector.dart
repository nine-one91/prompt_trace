import '../domain/captured_command.dart';
import '../domain/provider_event.dart';
import '../domain/review.dart';
import '../domain/session.dart';
import '../domain/session_result.dart';
import '../domain/session_status.dart';
import '../repositories/git_repository.dart';
import '../repositories/review_repository.dart';
import '../repositories/session_repository.dart';

final class SessionCollector {
  const SessionCollector({
    required SessionRepository sessionRepository,
    required GitRepository gitRepository,
    required ReviewRepository reviewRepository,
  }) : _sessionRepository = sessionRepository,
       _gitRepository = gitRepository,
       _reviewRepository = reviewRepository;

  final SessionRepository _sessionRepository;
  final GitRepository _gitRepository;
  final ReviewRepository _reviewRepository;

  Future<void> collect(ProviderEvent event) {
    return switch (event) {
      final SessionStarted started => _collectStart(started),
      final SessionEnded ended => _collectEnd(ended),
    };
  }

  Future<void> _collectStart(SessionStarted event) async {
    final existing = await _sessionRepository.findSessionById(event.sessionId);
    if (existing != null) {
      return;
    }

    final branch = await _gitRepository.currentBranch(repoPath: event.repoPath);
    final baselineCommit = await _gitRepository.headCommit(
      repoPath: event.repoPath,
    );
    final baselineStatus = await _gitRepository.statusShort(
      repoPath: event.repoPath,
    );

    await _sessionRepository.saveSession(
      Session(
        id: event.sessionId,
        provider: event.provider,
        model: event.model,
        prompt: event.prompt,
        repoPath: event.repoPath,
        branch: branch,
        startedAt: event.occurredAt,
        baselineCommit: baselineCommit,
        baselineStatus: baselineStatus,
        baselineDirty: baselineStatus.trim().isNotEmpty,
        metadata: event.rawMetadata,
      ),
    );
  }

  Future<void> _collectEnd(SessionEnded event) async {
    final record = await _sessionRepository.findSessionById(event.sessionId);
    final session = record?.session;

    if (session == null) {
      throw StateError('Session not found: ${event.sessionId}');
    }
    if (record?.result != null) {
      return;
    }

    final endedSession = _copySession(
      session,
      endedAt: event.occurredAt,
      latencyMs: event.occurredAt.difference(session.startedAt).inMilliseconds,
      status: event.status,
      errorMessage: event.errorMessage,
    );

    await _sessionRepository.updateSession(endedSession);

    late final SessionResult result;
    try {
      result = SessionResult.fromBaseline(
        id: '${session.id}-result',
        sessionId: session.id,
        responseText: event.responseText,
        tokenUsage: event.tokenUsage,
        finalStatus: await _gitRepository.statusShort(
          repoPath: session.repoPath,
        ),
        gitDiff: await _gitRepository.changedDiff(repoPath: session.repoPath),
        changedFiles: await _gitRepository.changedFiles(
          repoPath: session.repoPath,
        ),
        untrackedFiles: await _gitRepository.untrackedFiles(
          repoPath: session.repoPath,
        ),
        fileStats: await _gitRepository.fileStats(repoPath: session.repoPath),
        capturedCommands: const <CapturedCommand>[],
        baselineDirty: session.baselineDirty,
        createdAt: event.occurredAt,
      );
    } catch (error) {
      await _sessionRepository.updateSession(
        _copySession(
          endedSession,
          status: SessionStatus.failed,
          errorMessage: 'Git collection failed: ${_readableError(error)}',
        ),
      );
      return;
    }

    await _sessionRepository.saveResult(result);

    try {
      final review = await _reviewRepository.createReview(
        session: endedSession,
        result: result,
      );
      await _sessionRepository.saveReview(review);
    } catch (error) {
      await _sessionRepository.saveReview(
        Review.failed(
          id: '${session.id}-review',
          sessionId: session.id,
          errorMessage: _readableError(error),
          createdAt: event.occurredAt,
          reviewer: 'collector',
        ),
      );
    }
  }
}

Session _copySession(
  Session session, {
  DateTime? endedAt,
  int? latencyMs,
  SessionStatus? status,
  String? errorMessage,
}) {
  return Session(
    id: session.id,
    provider: session.provider,
    model: session.model,
    prompt: session.prompt,
    repoPath: session.repoPath,
    branch: session.branch,
    startedAt: session.startedAt,
    endedAt: endedAt ?? session.endedAt,
    latencyMs: latencyMs ?? session.latencyMs,
    status: status ?? session.status,
    errorMessage: errorMessage ?? session.errorMessage,
    baselineCommit: session.baselineCommit,
    baselineStatus: session.baselineStatus,
    baselineDirty: session.baselineDirty,
    metadata: session.metadata,
  );
}

String _readableError(Object error) {
  final message = error.toString();
  const exceptionPrefix = 'Exception: ';

  if (message.startsWith(exceptionPrefix)) {
    return message.substring(exceptionPrefix.length);
  }

  return message;
}
