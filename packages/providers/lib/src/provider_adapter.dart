import 'package:prompt_trace_core/core.dart';

abstract interface class ProviderAdapter {
  String get providerId;

  ProviderAdapterResult convert(Map<String, Object?> payload);
}

sealed class ProviderAdapterResult {
  const ProviderAdapterResult();

  bool get isSuccess;

  ProviderEvent? get event;

  String get errorCode;

  String get errorMessage;
}

final class ProviderAdapterSuccess extends ProviderAdapterResult {
  const ProviderAdapterSuccess(this.event);

  @override
  bool get isSuccess => true;

  @override
  final ProviderEvent event;

  @override
  String get errorCode => '';

  @override
  String get errorMessage => '';
}

final class ProviderAdapterFailure extends ProviderAdapterResult {
  const ProviderAdapterFailure({
    required this.errorCode,
    required this.errorMessage,
  });

  @override
  bool get isSuccess => false;

  @override
  ProviderEvent? get event => null;

  @override
  final String errorCode;

  @override
  final String errorMessage;
}
