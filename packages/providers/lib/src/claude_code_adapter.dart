import 'provider_adapter.dart';

final class ClaudeCodeAdapter implements ProviderAdapter {
  const ClaudeCodeAdapter();

  @override
  String get providerId => 'claude-code';
}
