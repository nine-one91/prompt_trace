import 'package:prompt_trace_review/review.dart';
import 'package:test/test.dart';

void main() {
  group('PromptSuggestions', () {
    const suggestions = PromptSuggestions();

    test('suggests clarity for vague prompts', () {
      final result = suggestions.generate('fix it');

      expect(
        result,
        contains('Clarify the expected behavior and current failure.'),
      );
    });

    test('suggests narrowing broad scope', () {
      final result = suggestions.generate('Refactor the whole app.');

      expect(
        result,
        contains('Narrow the scope to specific files or modules.'),
      );
    });

    test('suggests verification criteria when omitted', () {
      final result = suggestions.generate('Add a login error message.');

      expect(
        result,
        contains('Add explicit verification steps such as tests or commands.'),
      );
    });

    test('suggests file or module targets when omitted', () {
      final result = suggestions.generate(
        'Fix login failure and verify with tests.',
      );

      expect(
        result,
        contains('Name the target files, modules, or components.'),
      );
    });

    test('suggests completion criteria when omitted', () {
      final result = suggestions.generate(
        'Update packages/review/lib/src/review_engine.dart and run tests.',
      );

      expect(
        result,
        contains('Define completion criteria for when the task is done.'),
      );
    });

    test('can generate Korean suggestions', () {
      final result = const PromptSuggestions(
        language: ReviewLanguage.korean,
      ).generate('fix it');

      expect(result, contains('기대 동작과 현재 실패 상황을 명확히 설명하세요.'));
      expect(result, contains('테스트나 명령어 같은 명시적인 검증 단계를 추가하세요.'));
    });
  });
}
