final class TokenUsage {
  const TokenUsage({this.inputTokens = 0, this.outputTokens = 0});

  final int inputTokens;
  final int outputTokens;

  int get totalTokens => inputTokens + outputTokens;

  bool get isEmpty => totalTokens == 0;
}
