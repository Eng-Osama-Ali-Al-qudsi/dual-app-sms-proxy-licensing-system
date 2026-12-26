import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/di/core_providers.dart';
import '../../../../core/security/sensitive_data_redactor.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../../../authentication/presentation/providers/auth_providers.dart';
import '../../domain/entities/device_request.dart';
import '../../domain/services/whatsapp_activation_uri_builder.dart';
import '../providers/device_activation_providers.dart';

/// Non-SMS device activation screen submitting `pending` `/device_requests`
/// records and optionally building a WhatsApp handoff URI (`wa.me`).
class DeviceActivationScreen extends ConsumerStatefulWidget {
  const DeviceActivationScreen({super.key});

  @override
  ConsumerState<DeviceActivationScreen> createState() =>
      _DeviceActivationScreenState();
}

class _DeviceActivationScreenState
    extends ConsumerState<DeviceActivationScreen> {
  final _gatewayIdController = TextEditingController(text: 'gateway_0001');
  final _deviceIdController = TextEditingController();
  final _productIdController = TextEditingController(text: 'sms_proxy');
  final _deviceLabelController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _whatsappPhoneController = TextEditingController();

  bool _submitting = false;
  String? _feedback;
  Uri? _whatsappUri;

  @override
  void initState() {
    super.initState();
    final nowMs = ref.read(clockProvider).nowUtc().millisecondsSinceEpoch;
    _deviceIdController.text = 'dev_$nowMs';
  }

  @override
  void dispose() {
    _gatewayIdController.dispose();
    _deviceIdController.dispose();
    _productIdController.dispose();
    _deviceLabelController.dispose();
    _contactPhoneController.dispose();
    _whatsappPhoneController.dispose();
    super.dispose();
  }

  Future<void> _submit(String userId) async {
    final nowMs = ref.read(clockProvider).nowUtc().millisecondsSinceEpoch;
    final requestId = 'req_$nowMs';
    final deviceId = _deviceIdController.text.trim();
    final gatewayId = _gatewayIdController.text.trim();
    final productId = _productIdController.text.trim();
    final contactPhone = _contactPhoneController.text.trim();
    final whatsappPhone = _whatsappPhoneController.text.trim();
    final label = _deviceLabelController.text.trim();

    setState(() {
      _submitting = true;
      _feedback = null;
      _whatsappUri = null;
    });

    final channel = whatsappPhone.isNotEmpty
        ? ActivationChannel.whatsapp
        : (contactPhone.isNotEmpty
              ? ActivationChannel.phone
              : ActivationChannel.manual);

    final result = await ref
        .read(deviceActivationRepositoryProvider)
        .submitRequest(
          requestId: requestId,
          userId: userId,
          deviceId: deviceId,
          gatewayId: gatewayId,
          productId: productId,
          channel: channel,
          contactPhoneE164: contactPhone.isEmpty ? null : contactPhone,
          deviceLabel: label.isEmpty ? null : label,
        );

    if (!mounted) return;

    Uri? builtUri;
    String? feedback;
    if (result.isFailure) {
      final f = result.failureOrNull!;
      feedback = '${f.code}: ${f.message}';
    } else {
      feedback = 'OK: $requestId';
      if (whatsappPhone.isNotEmpty) {
        final uriRes = WhatsAppActivationUriBuilder.build(
          targetPhoneE164: whatsappPhone,
          requestId: requestId,
          deviceId: deviceId,
          productId: productId,
        );
        if (uriRes.isSuccess) {
          builtUri = uriRes.dataOrNull;
        } else {
          final f = uriRes.failureOrNull!;
          feedback = '$feedback · WhatsApp URI: ${f.code}';
        }
      }
    }

    setState(() {
      _submitting = false;
      _feedback = feedback;
      _whatsappUri = builtUri;
    });
  }

  Future<void> _copyUri(Uri uri) async {
    await Clipboard.setData(ClipboardData(text: uri.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.linkCopiedMessage)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final sessionAsync = ref.watch(authSessionStreamProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.deviceActivationTitle)),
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

            final requestsAsync = ref.watch(
              userDeviceRequestsStreamProvider(session.uid),
            );

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: colors.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.phonelink_setup_outlined,
                          color: colors.onSecondaryContainer,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.activationIntroBody,
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: colors.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _gatewayIdController,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: l10n.gatewayIdLabel,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _deviceIdController,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: l10n.deviceIdLabel,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _productIdController,
                          textDirection: TextDirection.ltr,
                          decoration: InputDecoration(
                            labelText: l10n.productIdLabel,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _deviceLabelController,
                          decoration: InputDecoration(
                            labelText: l10n.deviceLabelField,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _contactPhoneController,
                          textDirection: TextDirection.ltr,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: l10n.contactPhoneLabel,
                            hintText: '+9677XXXXXXXX',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _whatsappPhoneController,
                          textDirection: TextDirection.ltr,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: l10n.adminWhatsappPhoneLabel,
                            hintText: '+9677XXXXXXXX',
                          ),
                        ),
                        if (_feedback != null) ...[
                          const SizedBox(height: 10),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              _feedback!,
                              style: context.textTheme.bodySmall,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _submitting
                              ? null
                              : () => _submit(session.uid),
                          icon: const Icon(Icons.send_outlined),
                          label: Text(l10n.submitActivationRequestLabel),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_whatsappUri != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: colors.tertiaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.whatsappHandoffTitle,
                            style: context.textTheme.titleSmall?.copyWith(
                              color: colors.onTertiaryContainer,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.whatsappHonestyNotice,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: colors.onTertiaryContainer,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: SelectableText(
                              _whatsappUri.toString(),
                              style: context.textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => _copyUri(_whatsappUri!),
                            icon: const Icon(Icons.copy_outlined),
                            label: Text(l10n.copyLinkLabel),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  l10n.myRequestsTitle,
                  style: context.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                requestsAsync.when(
                  loading: () => const LoadingStateView(),
                  error: (_, _) => ErrorStateView(message: l10n.errorTitle),
                  data: (requests) {
                    if (requests.isEmpty) {
                      return EmptyStateView(
                        icon: Icons.inbox_outlined,
                        title: l10n.noRequestsTitle,
                      );
                    }
                    return Column(
                      children: [
                        for (final req in requests) ...[
                          Card(
                            child: ListTile(
                              title: Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  req.requestId,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      '${req.deviceId} · ${req.gatewayId}'
                                      '${req.contactPhone != null ? ' · ${SensitiveDataRedactor.maskPhone(req.contactPhone!)}' : ''}',
                                      style: context.textTheme.bodySmall,
                                    ),
                                  ),
                                  if (req.rejectionReason != null)
                                    Text(
                                      req.rejectionReason!,
                                      style: context.textTheme.bodySmall
                                          ?.copyWith(color: colors.error),
                                    ),
                                ],
                              ),
                              trailing: StatusBadge(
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
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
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
