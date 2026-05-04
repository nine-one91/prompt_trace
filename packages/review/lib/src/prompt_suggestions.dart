final class PromptSuggestions {
  const PromptSuggestions();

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
      suggestions.add('Clarify the expected behavior and current failure.');
    }

    if (normalized.contains('whole app') ||
        normalized.contains('entire app') ||
        normalized.contains('entire codebase') ||
        normalized.contains('everything') ||
        normalized.contains('refactor all')) {
      suggestions.add('Narrow the scope to specific files or modules.');
    }

    if (!_mentionsVerification(normalized)) {
      suggestions.add(
        'Add explicit verification steps such as tests or commands.',
      );
    }

    if (!_mentionsFileOrModuleTarget(normalized)) {
      suggestions.add('Name the target files, modules, or components.');
    }

    if (!_mentionsCompletionCriteria(normalized)) {
      suggestions.add('Define completion criteria for when the task is done.');
    }

    return List.unmodifiable(suggestions);
  }
}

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
