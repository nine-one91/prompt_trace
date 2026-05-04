import 'package:flutter/material.dart';

abstract final class PromptTraceColors {
  static const bgPage = Color(0xFF0F1115);
  static const bgSurface = Color(0xFF151922);
  static const bgElevated = Color(0xFF1B202B);
  static const bgSubtle = Color(0xFF11151D);
  static const borderDefault = Color(0xFF2A3140);
  static const borderMuted = Color(0xFF202633);
  static const textPrimary = Color(0xFFF3F4F6);
  static const textSecondary = Color(0xFFB7BFCC);
  static const textMuted = Color(0xFF7F8794);
  static const info = Color(0xFF60A5FA);
}

ThemeData buildPromptTraceTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: PromptTraceColors.bgPage,
    colorScheme: const ColorScheme.dark(
      primary: PromptTraceColors.info,
      surface: PromptTraceColors.bgSurface,
      onSurface: PromptTraceColors.textPrimary,
    ),
    fontFamily: 'system-ui',
    textTheme: const TextTheme(
      titleLarge: TextStyle(
        color: PromptTraceColors.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      titleMedium: TextStyle(
        color: PromptTraceColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      bodyMedium: TextStyle(
        color: PromptTraceColors.textSecondary,
        fontSize: 14,
        height: 1.4,
      ),
      labelMedium: TextStyle(
        color: PromptTraceColors.textMuted,
        fontSize: 12,
        height: 1.35,
      ),
    ),
  );
}
