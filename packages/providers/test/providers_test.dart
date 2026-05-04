import 'package:prompt_trace_providers/providers.dart';
import 'package:test/test.dart';

void main() {
  test('ClaudeCodeAdapter declares the v1 provider id', () {
    const adapter = ClaudeCodeAdapter();

    expect(adapter.providerId, 'claude-code');
  });
}
