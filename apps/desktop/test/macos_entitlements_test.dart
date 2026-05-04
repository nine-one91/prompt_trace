import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('macOS app can open the shared PromptTrace SQLite database path', () {
    for (final path in [
      'macos/Runner/DebugProfile.entitlements',
      'macos/Runner/Release.entitlements',
    ]) {
      final entitlements = File(path).readAsStringSync();

      expect(
        entitlements,
        isNot(contains(_enabledSandboxEntitlement)),
        reason:
            '$path must not enable App Sandbox because the Hook CLI and '
            'desktop app share a local SQLite path outside the app container.',
      );
    }
  });
}

const _enabledSandboxEntitlement = '''
\t<key>com.apple.security.app-sandbox</key>
\t<true/>''';
