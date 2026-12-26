import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/security/sensitive_data_redactor.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../../sms_queue/domain/entities/sms_queue_item.dart';
import '../../../sms_queue/presentation/providers/sms_queue_providers.dart';
import '../../domain/entities/gateway_info.dart';
import '../providers/gateway_providers.dart';

/// Authenticated Gateway & SMS Queue live console.
///
/// NOTE: Real automatic SMS dispatching stays OFF here until the user
/// explicitly authorizes live SMS testing with a designated phone number.
class GatewayConsoleScreen extends ConsumerStatefulWidget {
  const GatewayConsoleScreen({super.key});

  @override
  ConsumerState<GatewayConsoleScreen> createState() =>
      _GatewayConsoleScreenState();
}

class _GatewayConsoleScreenState extends ConsumerState<GatewayConsoleScreen> {
  final _gwIdController = TextEditingController();
  final _gwNameController = TextEditingController();
  final _gwPhoneController = TextEditingController();
  bool _registerBusy = false;
  String? _registerFeedback;

  @override
  void dispose() {
    _gwIdController.dispose();
    _gwNameController.dispose();
    _gwPhoneController.dispose();
    super.dispose();
  }

  Future<void> _registerGateway(String ownerUid) async {
    setState(() {
      _registerBusy = true;
      _registerFeedback = null;
    });
    final res = await ref
        .read(gatewayRepositoryProvider)
        .registerGateway(
          gatewayId: _gwIdController.text.trim(),
          ownerUid: ownerUid,
          phoneE164: _gwPhoneController.text.trim(),
          name: _gwNameController.text.trim(),
        );
    if (!mounted) return;
    setState(() {
      _registerBusy = false;
      _registerFeedback = res.fold(
        onSuccess: (gw) => 'OK: ${gw.gatewayId}',
        onFailure: (f) => '${f.code}: ${f.message}',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final sessionAsync = ref.watch(authSessionStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.gatewayConsoleTitle),
        actions: [
          IconButton(
            tooltip: l10n.smsDiagnosticsTitle,
            icon: const Icon(Icons.health_and_safety_outlined),
            onPressed: () => context.pushNamed(AppRoutes.smsDiagnosticsName),
          ),
          if (sessionAsync.asData?.value != null)
            IconButton(
              tooltip: l10n.signOutLabel,
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await ref.read(signInControllerProvider.notifier).signOut();
                if (context.mounted) {
                  context.goNamed(AppRoutes.signInName);
                }
              },
            ),
        ],
      ),
      body: SafeArea(
        child: sessionAsync.when(
          loading: () => const LoadingStateView(),
          error: (_, _) => ErrorStateView(message: l10n.errorTitle),
          data: (session) {
            if (session == null) {
              return EmptyStateView(
                icon: Icons.lock_outline,
                title: l10n.signInRequiredTitle,
                action: FilledButton.icon(
                  onPressed: () => context.goNamed(AppRoutes.signInName),
                  icon: const Icon(Icons.login),
                  label: Text(l10n.signInButtonLabel),
                ),
              );
            }

            final gatewaysAsync = ref.watch(ownerGatewaysProvider(session.uid));

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: colors.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  'UID: ${session.uid}',
                                  style: context.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: colors.onSecondaryContainer,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            StatusBadge(
                              label: session.isAdmin
                                  ? l10n.roleAdminLabel
                                  : l10n.roleOperatorLabel,
                              backgroundColor: colors.primaryContainer,
                              foregroundColor: colors.onPrimaryContainer,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.liveAutoSendDisabledNotice,
                          style: context.textTheme.bodySmall?.copyWith(
                            color: colors.onSecondaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                gatewaysAsync.when(
                  loading: () => const LoadingStateView(),
                  error: (_, _) => ErrorStateView(message: l10n.errorTitle),
                  data: (gateways) {
                    if (gateways.isEmpty) {
                      return EmptyStateView(
                        icon: Icons.router_outlined,
                        title: l10n.noGatewaysRegisteredTitle,
                      );
                    }
                    return Column(
                      children: [
                        for (final gw in gateways) ...[
                          _GatewayQueueCard(gateway: gw),
                          const SizedBox(height: 12),
                        ],
                      ],
                    );
                  },
                ),
                if (session.isAdmin) ...[
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.registerGatewayTitle,
                            style: context.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _gwIdController,
                            textDirection: TextDirection.ltr,
                            decoration: InputDecoration(
                              labelText: l10n.gatewayIdLabel,
                              hintText: 'gateway_0001',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _gwNameController,
                            decoration: InputDecoration(
                              labelText: l10n.gatewayNameLabel,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _gwPhoneController,
                            textDirection: TextDirection.ltr,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: l10n.gatewayPhoneLabel,
                              hintText: '+9677XXXXXXXX',
                            ),
                          ),
                          if (_registerFeedback != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _registerFeedback!,
                              style: context.textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _registerBusy
                                ? null
                                : () => _registerGateway(session.uid),
                            icon: const Icon(Icons.add_circle_outline),
                            label: Text(l10n.registerGatewayButtonLabel),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GatewayQueueCard extends ConsumerWidget {
  const _GatewayQueueCard({required this.gateway});

  final GatewayInfo gateway;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final queueAsync = ref.watch(
      gatewaySmsQueueStreamProvider(gateway.gatewayId),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        gateway.name ?? gateway.gatewayId,
                        style: context.textTheme.titleMedium,
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '${gateway.gatewayId} · ${SensitiveDataRedactor.maskPhone(gateway.phoneE164)}',
                          style: context.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: gateway.isActive
                      ? l10n.onlineLabel
                      : l10n.offlineLabel,
                  backgroundColor: gateway.isActive
                      ? colors.primaryContainer
                      : colors.errorContainer,
                  foregroundColor: gateway.isActive
                      ? colors.onPrimaryContainer
                      : colors.onErrorContainer,
                ),
              ],
            ),
            const Divider(height: 20),
            queueAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => Text(
                l10n.errorTitle,
                style: context.textTheme.bodySmall?.copyWith(
                  color: colors.error,
                ),
              ),
              data: (items) {
                final queued = items
                    .where((i) => i.status == SmsQueueStatus.queued)
                    .length;
                final processing = items
                    .where((i) => i.status == SmsQueueStatus.processing)
                    .length;
                final sent = items
                    .where((i) => i.status == SmsQueueStatus.sent)
                    .length;
                final failed = items
                    .where((i) => i.status == SmsQueueStatus.failed)
                    .length;
                final retry = items
                    .where((i) => i.status == SmsQueueStatus.retryPending)
                    .length;

                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _CountChip(label: 'queued', count: queued),
                    _CountChip(label: 'processing', count: processing),
                    _CountChip(label: 'sent', count: sent),
                    _CountChip(label: 'retry_pending', count: retry),
                    _CountChip(label: 'failed', count: failed),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          '$label: $count',
          style: context.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
