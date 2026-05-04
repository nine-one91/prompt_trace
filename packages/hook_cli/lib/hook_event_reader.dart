import 'dart:convert';
import 'dart:io';

final class HookEventReader {
  const HookEventReader();

  Future<HookEventReadResult> readFromStream(Stream<List<int>> input) async {
    final source = await utf8.decoder.bind(input).join();

    return _decode(source);
  }

  Future<HookEventReadResult> readFromFile(String path) async {
    try {
      final source = await File(path).readAsString();

      return _decode(source);
    } on FileSystemException catch (error) {
      return HookEventReadFailure(
        'Unable to read hook payload file: ${error.message}',
      );
    }
  }

  HookEventReadResult _decode(String source) {
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map) {
        return const HookEventReadFailure(
          'Invalid JSON: hook payload must be an object.',
        );
      }

      return HookEventReadSuccess(Map<String, Object?>.from(decoded));
    } on FormatException catch (error) {
      return HookEventReadFailure('Invalid JSON: ${error.message}');
    }
  }
}

sealed class HookEventReadResult {
  const HookEventReadResult();

  int get exitCode;

  Map<String, Object?> get payload;

  String get errorMessage;
}

final class HookEventReadSuccess extends HookEventReadResult {
  const HookEventReadSuccess(this.payload);

  @override
  int get exitCode => 0;

  @override
  final Map<String, Object?> payload;

  @override
  String get errorMessage => '';
}

final class HookEventReadFailure extends HookEventReadResult {
  const HookEventReadFailure(this.errorMessage);

  @override
  int get exitCode => 64;

  @override
  Map<String, Object?> get payload => const <String, Object?>{};

  @override
  final String errorMessage;
}
