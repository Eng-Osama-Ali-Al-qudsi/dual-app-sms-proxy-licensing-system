import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_state_views.dart';
import '../providers/sms_delivery_providers.dart';

/// Debug-only, strictly read-only card verifying live Firebase connectivity,
/// admin sign-in, read access to `administrators/{uid}`, and sign-out.
///
/// Rendered ONLY when `kDebugMode` is `true`. Never persists credentials,
/// never writes to RTDB, and never sends SMS.
class FirebaseLiveDiagnosticsCard extends ConsumerStatefulWidget {
  const FirebaseLiveDiagnosticsCard({super.key});

  @override
  ConsumerState<FirebaseLiveDiagnosticsCard> createState() =>
      _FirebaseLiveDiagnosticsCardState();
}

class _FirebaseLiveDiagnosticsCardState
    extends ConsumerState<FirebaseLiveDiagnosticsCard> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.clear();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      return;
    }
    // Clear password input from widget memory immediately upon submission.
    _passwordController.clear();
    await ref
        .read(firebaseDiagnosticsControllerProvider.notifier)
        .signInAndVerifyAdmin(email: email, password: password);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final connectedAsync = ref.watch(firebaseConnectedProvider);
    final diag = ref.watch(firebaseDiagnosticsControllerProvider);

    final isConnected = connectedAsync.asData?.value ?? false;
    final connectionLabel = connectedAsync.isLoading
        ? l10n.loadingLabel
        : (connectedAsync.hasError
              ? l10n.errorTitle
              : (isConnected ? l10n.onlineLabel : l10n.offlineLabel));

    final adminCheck = diag.adminCheck;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.firebaseDiagTitle,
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
              l10n.firebaseDiagSubtitle,
              style: context.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text('.info/connected'),
                    ),
                  ),
                ),
                StatusBadge(
                  label: connectionLabel,
                  backgroundColor: isConnected
                      ? colors.primaryContainer
                      : colors.errorContainer,
                  foregroundColor: isConnected
                      ? colors.onPrimaryContainer
                      : colors.onErrorContainer,
                ),
              ],
            ),
            const Divider(height: 24),
            if (diag.uid == null) ...[
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !diag.isBusy,
                decoration: InputDecoration(labelText: l10n.adminEmailLabel),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passwordController,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !diag.isBusy,
                decoration: InputDecoration(labelText: l10n.adminPasswordLabel),
                onSubmitted: (_) => _handleSignIn(),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: diag.isBusy ? null : _handleSignIn,
                  icon: diag.isBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login),
                  label: Text(l10n.signInAndCheckAdminLabel),
                ),
              ),
            ] else ...[
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  'UID: ${diag.uid}',
                  style: context.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (adminCheck != null)
                Row(
                  children: [
                    Expanded(
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          'administrators/${diag.uid}',
                          style: context.textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    StatusBadge(
                      label: adminCheck.isVerifiedAdmin
                          ? l10n.adminCheckSuccessLabel
                          : l10n.adminCheckFailedLabel,
                      backgroundColor: adminCheck.isVerifiedAdmin
                          ? colors.primaryContainer
                          : colors.errorContainer,
                      foregroundColor: adminCheck.isVerifiedAdmin
                          ? colors.onPrimaryContainer
                          : colors.onErrorContainer,
                    ),
                  ],
                ),
              if (adminCheck != null) ...[
                const SizedBox(height: 4),
                Text(
                  'exists=${adminCheck.exists}, active=${adminCheck.active}, role=${adminCheck.role ?? '-'}',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: diag.isBusy
                          ? null
                          : () => ref
                                .read(
                                  firebaseDiagnosticsControllerProvider
                                      .notifier,
                                )
                                .recheckAdminRecord(),
                      icon: const Icon(Icons.verified_user_outlined),
                      label: Text(l10n.recheckAdminLabel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: diag.isBusy
                          ? null
                          : () => ref
                                .read(
                                  firebaseDiagnosticsControllerProvider
                                      .notifier,
                                )
                                .signOut(),
                      icon: const Icon(Icons.logout),
                      label: Text(l10n.signOutLabel),
                    ),
                  ),
                ],
              ),
            ],
            if (diag.errorCode != null) ...[
              const SizedBox(height: 10),
              Text(
                '${l10n.errorTitle}: ${diag.errorCode}',
                style: context.textTheme.bodySmall?.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
