import 'review_language.dart';

final class PromptSuggestions {
  const PromptSuggestions({this.language = ReviewLanguage.english});

  final ReviewLanguage language;

  List<String> generate(String prompt) {
    final suggestions = <String>[];
    final normalized = prompt.trim().toLowerCase();
    final words = normalized
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.length <= 3 ||
        normalized == 'fix it' ||
        normalized == 'fix this' ||
        normalized == 'make it work') {
      suggestions.add(_message(_SuggestionMessage.clarity));
    }

    if (normalized.contains('whole app') ||
        normalized.contains('entire app') ||
        normalized.contains('entire codebase') ||
        normalized.contains('everything') ||
        normalized.contains('refactor all')) {
      suggestions.add(_message(_SuggestionMessage.scope));
    }

    if (!_mentionsVerification(normalized)) {
      suggestions.add(_message(_SuggestionMessage.verification));
    }

    if (!_mentionsFileOrModuleTarget(normalized)) {
      suggestions.add(_message(_SuggestionMessage.target));
    }

    if (!_mentionsCompletionCriteria(normalized)) {
      suggestions.add(_message(_SuggestionMessage.completion));
    }

    return List.unmodifiable(suggestions);
  }

  String _message(_SuggestionMessage message) {
    return switch ((language, message)) {
      (ReviewLanguage.korean, _SuggestionMessage.clarity) =>
        '기대 동작과 현재 실패 상황을 명확히 설명하세요.',
      (ReviewLanguage.korean, _SuggestionMessage.scope) =>
        '범위를 특정 파일이나 모듈로 좁히세요.',
      (ReviewLanguage.korean, _SuggestionMessage.verification) =>
        '테스트나 명령어 같은 명시적인 검증 단계를 추가하세요.',
      (ReviewLanguage.korean, _SuggestionMessage.target) =>
        '대상 파일, 모듈, 컴포넌트를 이름으로 지정하세요.',
      (ReviewLanguage.korean, _SuggestionMessage.completion) =>
        '작업 완료 기준을 정의하세요.',
      (ReviewLanguage.english, _SuggestionMessage.clarity) =>
        'Clarify the expected behavior and current failure.',
      (ReviewLanguage.english, _SuggestionMessage.scope) =>
        'Narrow the scope to specific files or modules.',
      (ReviewLanguage.english, _SuggestionMessage.verification) =>
        'Add explicit verification steps such as tests or commands.',
      (ReviewLanguage.english, _SuggestionMessage.target) =>
        'Name the target files, modules, or components.',
      (ReviewLanguage.english, _SuggestionMessage.completion) =>
        'Define completion criteria for when the task is done.',
    };
  }
}

enum _SuggestionMessage { clarity, scope, verification, target, completion }

bool _mentionsVerification(String prompt) {
  return prompt.contains('test') ||
      prompt.contains('verify') ||
      prompt.contains('verification') ||
      prompt.contains('validate') ||
      prompt.contains('check') ||
      prompt.contains('run ');
}

bool _mentionsFileOrModuleTarget(String prompt) {
  return RegExp(
        r'[\w./-]+\.(dart|yaml|json|md|sql|ts|js|py)',
      ).hasMatch(prompt) ||
      prompt.contains('lib/') ||
      prompt.contains('test/') ||
      prompt.contains('package ') ||
      prompt.contains('module ') ||
      prompt.contains('component ');
}

bool _mentionsCompletionCriteria(String prompt) {
  return prompt.contains('done') ||
      prompt.contains('complete') ||
      prompt.contains('completion') ||
      prompt.contains('acceptance') ||
      prompt.contains('success when') ||
      prompt.contains('until ') ||
      prompt.contains('when ');
}
