import 'package:flutter/services.dart';

final class ClaudeSettingsTargetPicker {
  const ClaudeSettingsTargetPicker();

  static const _channel = MethodChannel('prompt_trace/settings_picker');

  Future<String?> pick() async {
    try {
      final path = await _channel.invokeMethod<String>(
        'pickClaudeSettingsTarget',
      );
      final normalized = path?.trim();
      return normalized == null || normalized.isEmpty ? null : normalized;
    } on MissingPluginException {
      return null;
    }
  }
}
