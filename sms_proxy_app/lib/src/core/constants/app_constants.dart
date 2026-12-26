/// Application-wide immutable constants that do not hold secrets or credentials.
abstract final class AppConstants {
  /// Preserved Android application identifier. Do not modify without explicit
  /// architectural approval and ADR update.
  static const String androidApplicationId = 'com.oqdigital.sms_proxy_app';

  /// Default application display identifier.
  static const String appName = 'SMS Proxy';

  /// Supported locale language codes.
  static const List<String> supportedLanguageCodes = <String>['ar', 'en'];

  /// Default language code.
  static const String defaultLanguageCode = 'ar';

  /// Standard trial license duration defined by system policy (Stage 6).
  static const int trialLicenseDurationDays = 30;
}
