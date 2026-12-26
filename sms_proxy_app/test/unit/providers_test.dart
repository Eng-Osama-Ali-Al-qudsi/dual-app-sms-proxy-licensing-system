import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sms_proxy_app/src/core/di/core_providers.dart';
import 'package:sms_proxy_app/src/core/errors/failures.dart';
import 'package:sms_proxy_app/src/core/errors/result.dart';
import 'package:sms_proxy_app/src/features/dashboard/domain/entities/architecture_module.dart';
import 'package:sms_proxy_app/src/features/dashboard/domain/repositories/foundation_status_repository.dart';
import 'package:sms_proxy_app/src/features/dashboard/presentation/providers/dashboard_providers.dart';

final class _FailingFoundationRepository implements FoundationStatusRepository {
  const _FailingFoundationRepository();

  @override
  Result<List<ArchitectureModule>> getRegisteredModules() {
    return const Err<List<ArchitectureModule>>(
      UnexpectedFailure(message: 'Simulated failure'),
    );
  }
}

void main() {
  test(
    'LocaleController defaults to Arabic and ignores unsupported locales',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(localeProvider), const Locale('ar'));

      container.read(localeProvider.notifier).setLocale(const Locale('fr'));
      expect(container.read(localeProvider), const Locale('ar'));

      container.read(localeProvider.notifier).setLocale(const Locale('en'));
      expect(container.read(localeProvider), const Locale('en'));

      container.read(localeProvider.notifier).toggleLocale();
      expect(container.read(localeProvider), const Locale('ar'));
    },
  );

  test('ThemeModeController updates and toggles mode', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.system);

    container.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
    expect(container.read(themeModeProvider), ThemeMode.dark);

    container.read(themeModeProvider.notifier).toggleDarkLight();
    expect(container.read(themeModeProvider), ThemeMode.light);
  });

  test('architectureModulesProvider respects DI repository override', () {
    final container = ProviderContainer(
      overrides: [
        foundationStatusRepositoryProvider.overrideWithValue(
          const _FailingFoundationRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(architectureModulesProvider);
    expect(result.isFailure, isTrue);
    expect(result.failureOrNull?.message, 'Simulated failure');
  });
}
