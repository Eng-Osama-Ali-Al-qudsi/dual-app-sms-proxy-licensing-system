import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/administrator/presentation/screens/admin_mode_screen.dart';
import '../../features/authentication/presentation/screens/sign_in_screen.dart';
import '../../features/dashboard/presentation/screens/foundation_home_screen.dart';
import '../../features/dashboard/presentation/screens/settings_screen.dart';
import '../../features/device_activation/presentation/screens/device_activation_screen.dart';
import '../../features/gateway_management/presentation/screens/gateway_console_screen.dart';
import '../../features/sms_delivery/presentation/screens/sms_diagnostics_screen.dart';
import '../../shared/extensions/context_extensions.dart';
import '../../shared/widgets/app_state_views.dart';
import 'app_routes.dart';

/// Application router provider wired via Riverpod.
final goRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.homePath,
    routes: [
      GoRoute(
        path: AppRoutes.homePath,
        name: AppRoutes.homeName,
        builder: (context, state) => const FoundationHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.settingsPath,
        name: AppRoutes.settingsName,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.smsDiagnosticsPath,
        name: AppRoutes.smsDiagnosticsName,
        builder: (context, state) => const SmsDiagnosticsScreen(),
      ),
      GoRoute(
        path: AppRoutes.signInPath,
        name: AppRoutes.signInName,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: AppRoutes.gatewayConsolePath,
        name: AppRoutes.gatewayConsoleName,
        builder: (context, state) => const GatewayConsoleScreen(),
      ),
      GoRoute(
        path: AppRoutes.deviceActivationPath,
        name: AppRoutes.deviceActivationName,
        builder: (context, state) => const DeviceActivationScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminModePath,
        name: AppRoutes.adminModeName,
        builder: (context, state) => const AdminModeScreen(),
      ),
    ],
    errorBuilder: (context, state) {
      final l10n = context.l10n;
      return Scaffold(
        appBar: AppBar(title: Text(l10n.notFoundTitle)),
        body: EmptyStateView(
          icon: Icons.explore_off_outlined,
          title: l10n.notFoundTitle,
          subtitle: state.uri.path,
          action: FilledButton(
            onPressed: () => context.go(AppRoutes.homePath),
            child: Text(l10n.goHomeLabel),
          ),
        ),
      );
    },
  );
  ref.onDispose(router.dispose);
  return router;
});
