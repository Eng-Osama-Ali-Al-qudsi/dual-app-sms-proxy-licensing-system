import '../security/sensitive_data_redactor.dart';

/// Log severity levels.
enum LogLevel { debug, info, warning, error }

/// Abstract structured logger ensuring safe redaction across all layers.
abstract class AppLogger {
  void log(
    LogLevel level,
    String message, {
    String tag = 'App',
    Map<String, Object?>? metadata,
    Object? error,
  });

  void debug(
    String message, {
    String tag = 'App',
    Map<String, Object?>? metadata,
  }) {
    log(LogLevel.debug, message, tag: tag, metadata: metadata);
  }

  void info(
    String message, {
    String tag = 'App',
    Map<String, Object?>? metadata,
  }) {
    log(LogLevel.info, message, tag: tag, metadata: metadata);
  }

  void warning(
    String message, {
    String tag = 'App',
    Map<String, Object?>? metadata,
    Object? error,
  }) {
    log(LogLevel.warning, message, tag: tag, metadata: metadata, error: error);
  }

  void error(
    String message, {
    String tag = 'App',
    Map<String, Object?>? metadata,
    Object? error,
  }) {
    log(LogLevel.error, message, tag: tag, metadata: metadata, error: error);
  }
}

/// In-memory / sink-based safe logger that never uses `print` and always
/// redacts sensitive metadata keys.
final class SafeAppLogger extends AppLogger {
  SafeAppLogger({required this.onEmit, this.minLevel = LogLevel.info});

  final void Function(String formattedLine) onEmit;
  final LogLevel minLevel;

  @override
  void log(
    LogLevel level,
    String message, {
    String tag = 'App',
    Map<String, Object?>? metadata,
    Object? error,
  }) {
    if (level.index < minLevel.index) {
      return;
    }
    final sanitizedMeta = metadata == null
        ? null
        : SensitiveDataRedactor.redactMap(metadata);
    final buffer = StringBuffer('[${level.name.toUpperCase()}][$tag] $message');
    if (sanitizedMeta != null && sanitizedMeta.isNotEmpty) {
      buffer.write(' | meta=$sanitizedMeta');
    }
    if (error != null) {
      buffer.write(' | error=${error.runtimeType}');
    }
    onEmit(buffer.toString());
  }
}
