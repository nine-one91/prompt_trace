import 'dart:convert';
import 'dart:io';

final class PromptTraceSettings {
  const PromptTraceSettings({this.claudeSettingsPath});

  final String? claudeSettingsPath;
}

final class PromptTraceSettingsStore {
  const PromptTraceSettingsStore({required this.promptTraceRootPath});

  final String promptTraceRootPath;

  String get filePath => '$promptTraceRootPath/.prompttrace/settings.json';

  Future<PromptTraceSettings> load() async {
    final file = File(filePath);
    if (!file.existsSync()) {
      return const PromptTraceSettings();
    }

    try {
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is Map<Object?, Object?>) {
        final claudeSettingsPath = decoded['claudeSettingsPath'];
        return PromptTraceSettings(
          claudeSettingsPath: claudeSettingsPath is String
              ? claudeSettingsPath
              : null,
        );
      }
    } on FormatException {
      return const PromptTraceSettings();
    }

    return const PromptTraceSettings();
  }

  Future<void> save(PromptTraceSettings settings) async {
    final file = File(filePath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        if (settings.claudeSettingsPath != null)
          'claudeSettingsPath': settings.claudeSettingsPath,
      }),
    );
  }
}
