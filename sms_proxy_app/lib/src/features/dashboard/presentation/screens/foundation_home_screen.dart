import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/core_providers.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../domain/entities/architecture_module.dart';
import '../providers/dashboard_providers.dart';

/// Stage 2 architecture foundation overview screen.
class FoundationHomeScreen extends ConsumerStatefulWidget {
  const FoundationHomeScreen({super.key});

  @override
  ConsumerState<FoundationHomeScreen> createState() =>
      _FoundationHomeScreenState();
}

class _FoundationHomeScreenState extends ConsumerState<FoundationHomeScreen> {
  static const int _hiddenAdminTapThreshold = 7;
  int _adminTapCount = 0;
  DateTime? _lastAdminTap;

  void _handleHiddenAdminTap() {
    final now = DateTime.now();
    if (_lastAdminTap == null ||
        now.difference(_lastAdminTap!) > const Duration(seconds: 3)) {
      _adminTapCount = 1;
    } else {
      _adminTapCount++;
    }
    _lastAdminTap = now;
    if (_adminTapCount >= _hiddenAdminTapThreshold) {
      _adminTapCount = 0;
      context.pushNamed(AppRoutes.adminModeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final config = ref.watch(appConfigProvider);
    final modulesResult = ref.watch(architectureModulesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            tooltip: l10n.openSettingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.pushNamed(AppRoutes.settingsName),
          ),
        ],
      ),
      body: SafeArea(
        child: modulesResult.fold(
          onFailure: (failure) => ErrorStateView(
            message: failure.message,
            onRetry: () => ref.invalidate(architectureModulesProvider),
          ),
          onSuccess: (modules) {
            if (modules.isEmpty) {
              return EmptyStateView(title: l10n.emptyTitle);
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: _handleHiddenAdminTap,
                          child: StatusBadge(
                            label: l10n.stageBadgeLabel,
                            backgroundColor: colors.primaryContainer,
                            foregroundColor: colors.onPrimaryContainer,
                            icon: Icons.layers_outlined,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.dashboardTitle,
                          style: context.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        _MetadataRow(
                          label: l10n.appIdLabel,
                          value: AppConstants.androidApplicationId,
                        ),
                        const SizedBox(height: 6),
                        _MetadataRow(
                          label: l10n.environmentLabel,
                          value: config.environment.name,
                        ),
                        const SizedBox(height: 6),
                        _MetadataRow(
                          label: l10n.directionLabel,
                          value: context.isRtl
                              ? l10n.directionRtl
                              : l10n.directionLtr,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () => context.pushNamed(
                                AppRoutes.gatewayConsoleName,
                              ),
                              icon: const Icon(Icons.router_outlined),
                              label: Text(l10n.openGatewayConsoleLabel),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: () => context.pushNamed(
                                AppRoutes.deviceActivationName,
                              ),
                              icon: const Icon(Icons.phonelink_setup_outlined),
                              label: Text(l10n.openDeviceActivationLabel),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: () => context.pushNamed(
                                AppRoutes.smsDiagnosticsName,
                              ),
                              icon: const Icon(Icons.sms_outlined),
                              label: Text(l10n.openSmsDiagnosticsLabel),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  color: colors.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: colors.onSecondaryContainer,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.noticeTitle,
                                style: context.textTheme.titleSmall?.copyWith(
                                  color: colors.onSecondaryContainer,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.noticeBody,
                                style: context.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSecondaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  l10n.modulesSectionTitle,
                  style: context.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 600;
                    final itemWidth = isWide
                        ? (constraints.maxWidth - 12) / 2
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final module in modules)
                          SizedBox(
                            width: itemWidth,
                            child: _ModuleTile(module: module),
                          ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: context.textTheme.bodySmall?.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: context.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({required this.module});

  final ArchitectureModule module;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final isReady = module.readiness == ModuleReadiness.foundationReady;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              isReady ? Icons.check_circle_outline : Icons.schedule_outlined,
              color: isReady ? colors.primary : colors.outline,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.moduleName(module.id),
                    style: context.textTheme.titleSmall,
                  ),
                  Text(
                    l10n.plannedStageLabel(module.targetStage),
                    style: context.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            StatusBadge(
              label: isReady ? l10n.statusFoundation : l10n.statusPlanned,
              backgroundColor: isReady
                  ? colors.primaryContainer
                  : colors.surfaceContainerHighest,
              foregroundColor: isReady
                  ? colors.onPrimaryContainer
                  : colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
