import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/core_providers.dart';
import '../../../../core/platform/sms_platform_contract.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../providers/sms_delivery_providers.dart';

/// Debug-only manual single-SMS test card for an explicitly user-approved
/// destination number passed via `--dart-define=APPROVED_TEST_SMS_NUMBER=...`.
///
/// Safety guarantees:
/// - Rendered ONLY when `kDebugMode` is `true`.
/// - Never hardcodes a personal phone number in source control.
/// - Sends strictly **1** SMS after an explicit confirmation dialog.
/// - Persists `request_id` synchronously in Kotlin `DispatchLedgerStore` before
///   calling `SmsManager` (zero duplicate auto-retry).
/// - Displays honest `sentIntent` radio outcome (`sent_ok` != delivery proof).
class DebugSingleSmsTestCard extends ConsumerStatefulWidget {
  const DebugSingleSmsTestCard({
    super.key,
    required this.sendSmsGranted,
    required this.simState,
  });

  final bool sendSmsGranted;
  final SimCardState simState;

  static const String _definedTestPhone = String.fromEnvironment(
    'APPROVED_TEST_SMS_NUMBER',
  );

  @override
  ConsumerState<DebugSingleSmsTestCard> createState() =>
      _DebugSingleSmsTestCardState();
}

class _DebugSingleSmsTestCardState
    extends ConsumerState<DebugSingleSmsTestCard> {
  late final TextEditingController _phoneController;
  TextEditingController? _messageController;

  bool _sending = false;
  String? _activeRequestId;
  String? _statusMessage;
  DispatchLedgerEntry? _lastCallback;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(
      text: DebugSingleSmsTestCard._definedTestPhone,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final client = ref.read(nativeSmsPlatformClientProvider);
      client.setDispatchResultListener(_onNativeDispatchResult);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messageController ??= TextEditingController(
      text: context.l10n.defaultTestMessageBody,
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _messageController?.dispose();
    super.dispose();
  }

  void _onNativeDispatchResult(DispatchLedgerEntry entry) {
    if (!mounted) return;
    if (_activeRequestId != null && entry.requestId != _activeRequestId) {
      return;
    }
    setState(() {
      _lastCallback = entry;
      _statusMessage = null;
    });
    ref.read(smsDiagnosticsControllerProvider.notifier).refresh();
  }

  Future<void> _confirmAndSend() async {
    final l10n = context.l10n;
    final phoneRes = Validators.phoneNumber(_phoneController.text.trim());
    if (phoneRes.isFailure) {
      setState(() => _errorText = phoneRes.failureOrNull!.message);
      return;
    }
    final normalizedPhone = phoneRes.dataOrNull!;
    final body = (_messageController?.text ?? '').trim();
    if (body.isEmpty || body.length > 300) {
      setState(
        () => _errorText = 'Message body must be between 1 and 300 characters.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dl10n = dialogContext.l10n;
        return AlertDialog(
          title: Text(dl10n.confirmRealSmsTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dl10n.confirmRealSmsWarning),
              const SizedBox(height: 10),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  normalizedPhone,
                  style: dialogContext.textTheme.titleSmall,
                ),
              ),
              const SizedBox(height: 6),
              Text(body, style: dialogContext.textTheme.bodySmall),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(dl10n.cancelLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(dl10n.confirmSendLabel),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final nowMs = ref.read(clockProvider).nowUtc().millisecondsSinceEpoch;
    final requestId = 'dbg_test_$nowMs';
    final claimToken = 'dbg_tok_$nowMs';

    setState(() {
      _sending = true;
      _errorText = null;
      _lastCallback = null;
      _activeRequestId = requestId;
      _statusMessage = null;
    });

    final result = await ref
        .read(smsDeliveryRepositoryProvider)
        .sendSms(
          requestId: requestId,
          claimToken: claimToken,
          destinationPhone: normalizedPhone,
          messageBody: body,
        );

    if (!mounted) return;

    setState(() {
      _sending = false;
      result.fold(
        onSuccess: (receipt) {
          _statusMessage =
              '${l10n.smsHandoffAcceptedLabel} (parts: ${receipt.totalParts})';
        },
        onFailure: (f) {
          _errorText = '${f.code}: ${f.message}';
        },
      );
    });
    await ref.read(smsDiagnosticsControllerProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final ready =
        widget.sendSmsGranted && widget.simState == SimCardState.ready;
    final callback = _lastCallback;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.debugSingleSmsTitle,
                    style: context.textTheme.titleMedium,
                  ),
                ),
                StatusBadge(
                  label: l10n.debugOnlyBadge,
                  backgroundColor: colors.tertiaryContainer,
                  foregroundColor: colors.onTertiaryContainer,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.debugSingleSmsSubtitle,
              style: context.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.testDestinationPhoneLabel,
                hintText: '+9677XXXXXXXX',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _messageController,
              maxLength: 300,
              maxLines: 2,
              decoration: InputDecoration(labelText: l10n.testMessageBodyLabel),
            ),
            if (!ready) ...[
              const SizedBox(height: 6),
              Text(
                l10n.smsNeedsPermissionAndSimNotice,
                style: context.textTheme.bodySmall?.copyWith(
                  color: colors.error,
                ),
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  _errorText!,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (_statusMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _statusMessage!,
                style: context.textTheme.bodySmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (callback != null) ...[
              const SizedBox(height: 8),
              StatusBadge(
                label: switch (callback.state) {
                  DispatchLedgerState.sentOk => l10n.sentIntentOkLabel,
                  DispatchLedgerState.sendFailedConfirmed =>
                    '${l10n.sentIntentFailedLabel} (${callback.errorCode ?? callback.sentResultCode})',
                  DispatchLedgerState.ambiguousNoAutoRetry ||
                  DispatchLedgerState.dispatchStarted =>
                    l10n.sentIntentAmbiguousLabel,
                },
                backgroundColor: callback.state == DispatchLedgerState.sentOk
                    ? colors.primaryContainer
                    : colors.errorContainer,
                foregroundColor: callback.state == DispatchLedgerState.sentOk
                    ? colors.onPrimaryContainer
                    : colors.onErrorContainer,
              ),
              const SizedBox(height: 4),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  'request_id: ${callback.requestId} · code: ${callback.sentResultCode ?? '-'}',
                  style: context.textTheme.bodySmall,
                ),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: (!ready || _sending) ? null : _confirmAndSend,
              icon: _sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sms_outlined),
              label: Text(l10n.sendOneTestSmsLabel),
            ),
          ],
        ),
      ),
    );
  }
}
