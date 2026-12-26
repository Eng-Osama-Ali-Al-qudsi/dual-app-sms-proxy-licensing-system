/// Supported runtime environments.
enum AppEnvironment { development, staging, production }

/// Non-sensitive runtime configuration injected via dependency injection.
///
/// Secrets, API keys, service account credentials, and passwords must NEVER
/// be stored in this class.
final class AppConfig {
  const AppConfig({
    required this.environment,
    required this.appVersion,
    this.enableVerboseLogging = false,
  });

  /// Safe default configuration for local development.
  factory AppConfig.development() => const AppConfig(
    environment: AppEnvironment.development,
    appVersion: '1.0.0+1',
    enableVerboseLogging: true,
  );

  final AppEnvironment environment;
  final String appVersion;
  final bool enableVerboseLogging;

  bool get isProduction => environment == AppEnvironment.production;
}
