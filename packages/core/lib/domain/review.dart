import 'review_finding.dart';
import 'review_status.dart';
import 'risk_level.dart';

final class Review {
  const Review({
    required this.id,
    required this.sessionId,
    required this.status,
    required this.createdAt,
    this.requirementScore,
    this.riskLevel,
    this.summary = '',
    this.findings = const <ReviewFinding>[],
    this.missingTests = const <String>[],
    this.promptSuggestions = const <String>[],
    this.reviewer = 'unknown',
    this.errorMessage,
  });

  const Review.pending({
    required String id,
    required String sessionId,
    required DateTime createdAt,
    String reviewer = 'unknown',
  }) : this(
         id: id,
         sessionId: sessionId,
         status: ReviewStatus.pending,
         createdAt: createdAt,
         reviewer: reviewer,
       );

  const Review.completed({
    required String id,
    required String sessionId,
    required int requirementScore,
    required RiskLevel riskLevel,
    required String summary,
    required DateTime createdAt,
    List<ReviewFinding> findings = const <ReviewFinding>[],
    List<String> missingTests = const <String>[],
    List<String> promptSuggestions = const <String>[],
    String reviewer = 'unknown',
  }) : this(
         id: id,
         sessionId: sessionId,
         status: ReviewStatus.completed,
         requirementScore: requirementScore,
         riskLevel: riskLevel,
         summary: summary,
         findings: findings,
         missingTests: missingTests,
         promptSuggestions: promptSuggestions,
         reviewer: reviewer,
         createdAt: createdAt,
       );

  const Review.failed({
    required String id,
    required String sessionId,
    required String errorMessage,
    required DateTime createdAt,
    String reviewer = 'unknown',
  }) : this(
         id: id,
         sessionId: sessionId,
         status: ReviewStatus.failed,
         errorMessage: errorMessage,
         reviewer: reviewer,
         createdAt: createdAt,
       );

  final String id;
  final String sessionId;
  final ReviewStatus status;
  final int? requirementScore;
  final RiskLevel? riskLevel;
  final String summary;
  final List<ReviewFinding> findings;
  final List<String> missingTests;
  final List<String> promptSuggestions;
  final String reviewer;
  final String? errorMessage;
  final DateTime createdAt;
}
