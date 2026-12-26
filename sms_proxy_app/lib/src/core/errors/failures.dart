/// Base type for typed, non-sensitive failures propagated to domain and UI layers.
sealed class Failure {
  const Failure({required this.code, required this.message, this.cause});

  /// Stable machine-readable error code suitable for telemetry and localization.
  final String code;

  /// Safe, human-readable diagnostic message without PII or secrets.
  final String message;

  /// Optional underlying cause for internal diagnostics (never expose secrets).
  final Object? cause;

  @override
  String toString() => '$runtimeType(code: $code, message: $message)';
}

final class ValidationFailure extends Failure {
  const ValidationFailure({
    super.code = 'validation_error',
    required super.message,
    super.cause,
  });
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure({
    super.code = 'unauthorized',
    required super.message,
    super.cause,
  });
}

final class ForbiddenFailure extends Failure {
  const ForbiddenFailure({
    super.code = 'forbidden',
    required super.message,
    super.cause,
  });
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure({
    super.code = 'not_found',
    required super.message,
    super.cause,
  });
}

final class ConflictFailure extends Failure {
  const ConflictFailure({
    super.code = 'conflict',
    required super.message,
    super.cause,
  });
}

final class NetworkFailure extends Failure {
  const NetworkFailure({
    super.code = 'network_error',
    required super.message,
    super.cause,
  });
}

final class PlatformFailure extends Failure {
  const PlatformFailure({
    super.code = 'platform_error',
    required super.message,
    super.cause,
  });
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure({
    super.code = 'unexpected_error',
    required super.message,
    super.cause,
  });
}
