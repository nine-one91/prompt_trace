import 'review.dart';
import 'session.dart';
import 'session_result.dart';

final class SessionRecord {
  const SessionRecord({required this.session, this.result, this.review});

  final Session session;
  final SessionResult? result;
  final Review? review;
}
