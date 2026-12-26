import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform/sms_platform_contract.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../providers/sms_delivery_providers.dart';
import '../widgets/debug_single_sms_test_card.dart';
import '../widgets/firebase_live_diagnostics_card.dart';

/// Stage 5 diagnostics screen for permissions, SIM, network, `specialUse`
/// foreground service control, live Firebase connectivity (Stage 4 approved),
/// and crash-safe dispatch ledger reconciliation.
///
/// Real SIM SMS sending remains paused until the user designates an approved
/// test destination number and confirms sending explicitly.
class SmsDiagnosticsScreen extends ConsumerWidget {
  const SmsDiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final asyncState = ref.watch(smsDiagnosticsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.smsDiagnosticsTitle),
        actions: [
          IconButton(
            tooltip: l10n.refreshLabel,
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(smsDiagnosticsControllerProvider.notifier).refresh(),
          ),
        ],
      ),
      body: SafeArea(
        child: asyncState.when(
          loading: () => const LoadingStateView(),
          error: (err, _) => ErrorStateView(
            message: l10n.errorTitle,
            onRetry: () =>
                ref.read(smsDiagnosticsControllerProvider.notifier).refresh(),
          ),
          data: (data) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: colors.tertiaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.block_outlined,
                        color: colors.onTertiaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.realSmsBlockedNotice,
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: colors.onTertiaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (kDebugMode) ...[
                const FirebaseLiveDiagnosticsCard(),
                const SizedBox(height: 12),
                DebugSingleSmsTestCard(
                  sendSmsGranted: data.permissions.sendSmsGranted,
                  simState: data.simState,
                ),
                const SizedBox(height: 12),
              ],
              _StatusCard(
                title: l10n.permissionsSectionTitle,
                children: [
                  _StatusLine(
                    label: l10n.sendSmsPermissionLabel,
                    value: data.permissions.sendSmsGranted
                        ? l10n.grantedLabel
                        : l10n.deniedLabel,
                    ok: data.permissions.sendSmsGranted,
                  ),
                  const SizedBox(height: 8),
                  _StatusLine(
                    label: l10n.notificationsPermissionLabel,
                    value: data.permissions.postNotificationsGranted
                        ? l10n.grantedLabel
                        : l10n.deniedLabel,
                    ok: data.permissions.postNotificationsGranted,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () => ref
                        .read(smsDiagnosticsControllerProvider.notifier)
                        .requestPermissions(),
                    icon: const Icon(Icons.security_outlined),
                    label: Text(l10n.requestPermissionsLabel),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _StatusCard(
                title: l10n.deviceStatusTitle,
                children: [
                  _StatusLine(
                    label: l10n.simStateLabel,
                    value: l10n.simStateName(data.simState),
                    ok: data.simState == SimCardState.ready,
                  ),
                  const SizedBox(height: 8),
                  _StatusLine(
                    label: l10n.networkStateLabel,
                    value: data.networkConnected
                        ? l10n.onlineLabel
                        : l10n.offlineLabel,
                    ok: data.networkConnected,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _StatusCard(
                title: l10n.gatewayServiceTitle,
                children: [
                  _StatusLine(
                    label: l10n.foregroundServiceTypeLabel,
                    value: 'specialUse',
                    ok: true,
                  ),
                  const SizedBox(height: 8),
                  _StatusLine(
                    label: l10n.serviceStatusLabel,
                    value: data.serviceRunning
                        ? l10n.runningLabel
                        : l10n.stoppedLabel,
                    ok: data.serviceRunning,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed:
                              data.serviceRunning ||
                                  !data.permissions.sendSmsGranted
                              ? null
                              : () async {
                                  final errCode = await ref
                                      .read(
                                        smsDiagnosticsControllerProvider
                                            .notifier,
                                      )
                                      .toggleGatewayService(start: true);
                                  if (errCode != null && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(errCode)),
                                    );
                                  }
                                },
                          child: Text(l10n.startServiceLabel),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: !data.serviceRunning
                              ? null
                              : () => ref
                                    .read(
                                      smsDiagnosticsControllerProvider.notifier,
                                    )
                                    .toggleGatewayService(start: false),
                          child: Text(l10n.stopServiceLabel),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _StatusCard(
                title: l10n.dispatchLedgerTitle,
                children: [
                  Text(
                    l10n.sentSemanticsNote,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _StatusLine(
                    label: l10n.ledgerEntriesCountLabel,
                    value: '${data.ledgerEntries.length}',
                    ok: true,
                  ),
                  const SizedBox(height: 6),
                  _StatusLine(
                    label: l10n.ambiguousEntriesLabel,
                    value: '${data.ambiguousCount}',
                    ok: data.ambiguousCount == 0,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => ref
                        .read(smsDiagnosticsControllerProvider.notifier)
                        .reconcileInterrupted(),
                    icon: const Icon(Icons.sync_problem_outlined),
                    label: Text(l10n.reconcileLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.textTheme.titleMedium),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.label,
    required this.value,
    required this.ok,
  });

  final String label;
  final String value;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Row(
      children: [
        Expanded(child: Text(label, style: context.textTheme.bodyMedium)),
        StatusBadge(
          label: value,
          backgroundColor: ok ? colors.primaryContainer : colors.errorContainer,
          foregroundColor: ok
              ? colors.onPrimaryContainer
              : colors.onErrorContainer,
        ),
      ],
    );
  }
}
