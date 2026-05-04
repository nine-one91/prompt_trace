import 'package:prompt_trace_core/core.dart';
import 'package:test/test.dart';

void main() {
  test('defines the documented core status enums', () {
    expect(SessionStatus.values.map((status) => status.name), [
      'running',
      'completed',
      'failed',
      'cancelled',
    ]);
    expect(ReviewStatus.values.map((status) => status.name), [
      'pending',
      'completed',
      'failed',
    ]);
    expect(Reliability.values.map((reliability) => reliability.name), [
      'high',
      'low',
    ]);
    expect(RiskLevel.values.map((riskLevel) => riskLevel.name), [
      'low',
      'medium',
      'high',
    ]);
  });
}
