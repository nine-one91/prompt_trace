import 'risk_level.dart';

final class ReviewFinding {
  const ReviewFinding({
    required this.title,
    required this.severity,
    required this.filePath,
    required this.description,
    required this.recommendation,
    this.lineNumber,
  });

  final String title;
  final RiskLevel severity;
  final String filePath;
  final int? lineNumber;
  final String description;
  final String recommendation;
}
