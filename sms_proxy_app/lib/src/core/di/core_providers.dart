import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../constants/app_constants.dart';
import '../utils/app_logger.dart';
import '../utils/clock.dart';

/// Application runtime configuration provider.
final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.development();
});

/// UTC clock abstraction provider for deterministic testing.
final clockProvider = Provider<Clock>((ref) {
  return const SystemUtcClock();
});

/// Structured, redacting logger provider.
final appLoggerProvider = Provider<AppLogger>((ref) {
  final config = ref.watch(appConfigProvider);
  return SafeAppLogger(
    minLevel: config.enableVerboseLogging ? LogLevel.debug : LogLevel.info,
    onEmit: (line) => debugPrint(line),
  );
});

/// Manages the active UI locale (Arabic RTL / English LTR).
final class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => const Locale(AppConstants.defaultLanguageCode);

  void setLocale(Locale locale) {
    if (!AppConstants.supportedLanguageCodes.contains(locale.languageCode)) {
      return;
    }
    state = locale;
  }

  void toggleLocale() {
    state = state.languageCode == 'ar'
        ? const Locale('en')
        : const Locale('ar');
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

/// Manages the active Material theme mode (system / light / dark).
final class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setThemeMode(ThemeMode mode) {
    state = mode;
  }

  void toggleDarkLight() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);
