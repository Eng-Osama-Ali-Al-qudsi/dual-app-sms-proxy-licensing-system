/// Base exception thrown inside data sources before being mapped to a [Failure].
class AppException implements Exception {
  const AppException({required this.code, required this.message, this.cause});

  final String code;
  final String message;
  final Object? cause;

  @override
  String toString() => 'AppException(code: $code, message: $message)';
}

final class DataSourceException extends AppException {
  const DataSourceException({
    super.code = 'data_source_error',
    required super.message,
    super.cause,
  });
}

final class PermissionDeniedException extends AppException {
  const PermissionDeniedException({
    super.code = 'permission_denied',
    required super.message,
    super.cause,
  });
}
