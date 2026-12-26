import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/core_providers.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../../device_activation/domain/entities/device_request.dart';
import '../../../device_approval/domain/entities/approved_device.dart';
import '../../../device_approval/presentation/providers/device_approval_providers.dart';
import '../../../licensing/domain/entities/license_record.dart';
import '../../../licensing/presentation/providers/licensing_providers.dart';

/// Hidden Admin Mode screen reached via a 7-tap UX gesture.
///
/// SECURITY: There is intentionally NO hardcoded PIN or client-side secret.
/// Real authorization is enforced strictly by Firebase RTDB rules against
/// `/administrators/{auth.uid}/active == true`.
class AdminModeScreen extends ConsumerStatefulWidget {
  const AdminModeScreen({super.key});

  @override
  ConsumerState<AdminModeScreen> createState() => _AdminModeScreenState();
}

class _AdminModeScreenState extends ConsumerState<AdminModeScreen> {
  bool _actionBusy = false;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _approveRequest(DeviceRequest req, String adminUid) async {
    final nowMs = ref.read(clockProvider).nowUtc().millisecondsSinceEpoch;
    final rawLic = 'lic_${nowMs}_${req.requestId}';
    final licenseId = rawLic.length <= 128 ? rawLic : rawLic.substring(0, 128);

    setState(() => _actionBusy = true);
    final res = await ref
        .read(deviceApprovalRepositoryProvider)
        .approveRequest(
          request: req,
          adminUid: adminUid,
          licenseId: licenseId,
          licenseStatus: LicenseStatus.trial,
          licenseDuration: const Duration(
            days: AppConstants.trialLicenseDurationDays,
          ),
        );
    if (!mounted) return;
    setState(() => _actionBusy = false);
    _showMessage(
      res.fold(
        onSuccess: (_) => context.l10n.actionSuccessLabel,
        onFailure: (f) => '${f.code}: ${f.message}',
      ),
    );
  }

  Future<void> _rejectRequest(DeviceRequest req, String adminUid) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final l10n = dialogContext.l10n;
        return AlertDialog(
          title: Text(l10n.rejectLabel),
          content: TextField(
            controller: controller,
            maxLength: 240,
            decoration: InputDecoration(labelText: l10n.rejectionReasonLabel),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancelLabel),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: Text(l10n.rejectLabel),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (reason == null || !mounted) return;

    setState(() => _actionBusy = true);
    final res = await ref
        .read(deviceApprovalRepositoryProvider)
        .rejectRequest(request: req, adminUid: adminUid, reason: reason);
    if (!mounted) return;
    setState(() => _actionBusy = false);
    _showMessage(
      res.fold(
        onSuccess: (_) => context.l10n.actionSuccessLabel,
        onFailure: (f) => '${f.code}: ${f.message}',
      ),
    );
  }

  Future<void> _revokeDevice(String deviceId, String adminUid) async {
    setState(() => _actionBusy = true);
    final res = await ref
        .read(deviceApprovalRepositoryProvider)
        .revokeDevice(deviceId: deviceId, adminUid: adminUid);
    if (!mounted) return;
    setState(() => _actionBusy = false);
    _showMessage(
      res.fold(
        onSuccess: (_) => context.l10n.actionSuccessLabel,
        onFailure: (f) => '${f.code}: ${f.message}',
      ),
    );
  }

  Future<void> _updateLicense(
    LicenseRecord license,
    String adminUid,
    LicenseStatus newStatus,
  ) async {
    setState(() => _actionBusy = true);
    final res = await ref
        .read(licenseRepositoryProvider)
        .updateLicenseStatus(
          licenseId: license.licenseId,
          adminUid: adminUid,
          newStatus: newStatus,
        );
    if (!mounted) return;
    setState(() => _actionBusy = false);
    _showMessage(
      res.fold(
        onSuccess: (_) => context.l10n.actionSuccessLabel,
        onFailure: (f) => '${f.code}: ${f.message}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final sessionAsync = ref.watch(authSessionStreamProvider);

    return sessionAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(l10n.adminModeTitle)),
        body: const LoadingStateView(),
      ),
      error: (_, _) => Scaffold(
        appBar: AppBar(title: Text(l10n.adminModeTitle)),
        body: ErrorStateView(message: l10n.errorTitle),
      ),
      data: (session) {
        if (session == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.adminModeTitle)),
            body: EmptyStateView(
              icon: Icons.admin_panel_settings_outlined,
              title: l10n.signInRequiredTitle,
              subtitle: l10n.adminHiddenHint,
              action: FilledButton.icon(
                onPressed: () => context.goNamed(AppRoutes.signInName),
                icon: const Icon(Icons.login),
                label: Text(l10n.signInButtonLabel),
              ),
            ),
          );
        }

        if (!session.isAdmin) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.adminModeTitle)),
            body: EmptyStateView(
              icon: Icons.block_outlined,
              title: l10n.accessDeniedTitle,
              subtitle: l10n.accessDeniedBody,
              action: OutlinedButton(
                onPressed: () => context.go(AppRoutes.homePath),
                child: Text(l10n.goHomeLabel),
              ),
            ),
          );
        }

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(l10n.adminModeTitle),
              bottom: TabBar(
                tabs: [
                  Tab(text: l10n.tabRequestsLabel),
                  Tab(text: l10n.tabDevicesLabel),
                  Tab(text: l10n.tabLicensesLabel),
                ],
              ),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    color: colors.secondaryContainer,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      l10n.adminHiddenHint,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                  if (_actionBusy) const LinearProgressIndicator(),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _RequestsTab(
                          adminUid: session.uid,
                          busy: _actionBusy,
                          onApprove: (req) => _approveRequest(req, session.uid),
                          onReject: (req) => _rejectRequest(req, session.uid),
                        ),
                        _DevicesTab(
                          busy: _actionBusy,
                          onRevoke: (id) => _revokeDevice(id, session.uid),
                        ),
                        _LicensesTab(
                          busy: _actionBusy,
                          onUpdateStatus: (lic, status) =>
                              _updateLicense(lic, session.uid, status),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RequestsTab extends ConsumerWidget {
  const _RequestsTab({
    required this.adminUid,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final String adminUid;
  final bool busy;
  final ValueChanged<DeviceRequest> onApprove;
  final ValueChanged<DeviceRequest> onReject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final async = ref.watch(allDeviceRequestsStreamProvider);

    return async.when(
      loading: () => const LoadingStateView(),
      error: (_, _) => ErrorStateView(message: l10n.errorTitle),
      data: (requests) {
        if (requests.isEmpty) {
          return EmptyStateView(
            icon: Icons.inbox_outlined,
            title: l10n.noRequestsTitle,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: requests.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final req = requests[index];
            final isPending = req.status == DeviceRequestStatus.pending;
            return Card(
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
                              req.requestId,
                              style: context.textTheme.titleSmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        StatusBadge(
                          label: switch (req.status) {
                            DeviceRequestStatus.pending =>
                              l10n.pendingStatusLabel,
                            DeviceRequestStatus.approved =>
                              l10n.approvedStatusLabel,
                            DeviceRequestStatus.rejected =>
                              l10n.rejectedStatusLabel,
                          },
                          backgroundColor: switch (req.status) {
                            DeviceRequestStatus.approved =>
                              colors.primaryContainer,
                            DeviceRequestStatus.rejected =>
                              colors.errorContainer,
                            DeviceRequestStatus.pending =>
                              colors.surfaceContainerHighest,
                          },
                          foregroundColor: switch (req.status) {
                            DeviceRequestStatus.approved =>
                              colors.onPrimaryContainer,
                            DeviceRequestStatus.rejected =>
                              colors.onErrorContainer,
                            DeviceRequestStatus.pending =>
                              colors.onSurfaceVariant,
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '${req.deviceId} · ${req.gatewayId} · ${req.productId}',
                        style: context.textTheme.bodySmall,
                      ),
                    ),
                    if (isPending) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: busy ? null : () => onApprove(req),
                            icon: const Icon(Icons.check_circle_outline),
                            label: Text(l10n.approveTrial30Label),
                          ),
                          OutlinedButton.icon(
                            onPressed: busy ? null : () => onReject(req),
                            icon: const Icon(Icons.cancel_outlined),
                            label: Text(l10n.rejectLabel),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _DevicesTab extends ConsumerWidget {
  const _DevicesTab({required this.busy, required this.onRevoke});

  final bool busy;
  final ValueChanged<String> onRevoke;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final async = ref.watch(allDevicesStreamProvider);

    return async.when(
      loading: () => const LoadingStateView(),
      error: (_, _) => ErrorStateView(message: l10n.errorTitle),
      data: (devices) {
        if (devices.isEmpty) {
          return EmptyStateView(
            icon: Icons.devices_outlined,
            title: l10n.noDevicesTitle,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: devices.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final dev = devices[index];
            return Card(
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
                              dev.deviceId,
                              style: context.textTheme.titleSmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        StatusBadge(
                          label: switch (dev.approvalStatus) {
                            DeviceApprovalStatus.approved =>
                              l10n.approvedStatusLabel,
                            DeviceApprovalStatus.rejected =>
                              l10n.rejectedStatusLabel,
                            DeviceApprovalStatus.revoked =>
                              l10n.revokedStatusLabel,
                          },
                          backgroundColor: dev.isApproved
                              ? colors.primaryContainer
                              : colors.errorContainer,
                          foregroundColor: dev.isApproved
                              ? colors.onPrimaryContainer
                              : colors.onErrorContainer,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '${dev.gatewayId} · license: ${dev.licenseId ?? '-'}',
                        style: context.textTheme.bodySmall,
                      ),
                    ),
                    if (dev.isApproved) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: busy ? null : () => onRevoke(dev.deviceId),
                        icon: const Icon(Icons.block_outlined),
                        label: Text(l10n.revokeDeviceLabel),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _LicensesTab extends ConsumerWidget {
  const _LicensesTab({required this.busy, required this.onUpdateStatus});

  final bool busy;
  final void Function(LicenseRecord license, LicenseStatus status)
  onUpdateStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final nowUtc = ref.read(clockProvider).nowUtc();
    final async = ref.watch(allLicensesStreamProvider);

    return async.when(
      loading: () => const LoadingStateView(),
      error: (_, _) => ErrorStateView(message: l10n.errorTitle),
      data: (licenses) {
        if (licenses.isEmpty) {
          return EmptyStateView(
            icon: Icons.verified_user_outlined,
            title: l10n.noLicensesTitle,
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                l10n.serverClockNote,
                style: context.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            for (final lic in licenses) ...[
              Builder(
                builder: (context) {
                  final effective = lic.effectiveStatusAt(nowUtc);
                  final usable = lic.isUsableAt(nowUtc);
                  return Card(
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
                                    lic.licenseId,
                                    style: context.textTheme.titleSmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              StatusBadge(
                                label: l10n.licenseStatusLabel(
                                  effective.toWire(),
                                ),
                                backgroundColor: usable
                                    ? colors.primaryContainer
                                    : colors.errorContainer,
                                foregroundColor: usable
                                    ? colors.onPrimaryContainer
                                    : colors.onErrorContainer,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${l10n.licenseRevisionLabel}: ${lic.revision} · '
                            '${l10n.licenseExpiresLabel}: '
                            '${lic.expiresAtUtc.toIso8601String().split('T').first}',
                            style: context.textTheme.bodySmall,
                          ),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              '${lic.deviceId} · ${lic.productId}',
                              style: context.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.tonal(
                                onPressed: busy
                                    ? null
                                    : () => onUpdateStatus(
                                        lic,
                                        LicenseStatus.active,
                                      ),
                                child: Text(l10n.activateLabel),
                              ),
                              OutlinedButton(
                                onPressed: busy
                                    ? null
                                    : () => onUpdateStatus(
                                        lic,
                                        LicenseStatus.suspended,
                                      ),
                                child: Text(l10n.suspendLabel),
                              ),
                              OutlinedButton(
                                onPressed: busy
                                    ? null
                                    : () => onUpdateStatus(
                                        lic,
                                        LicenseStatus.revoked,
                                      ),
                                child: Text(l10n.revokeLabel),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}
