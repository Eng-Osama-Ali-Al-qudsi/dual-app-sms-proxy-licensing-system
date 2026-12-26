import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../providers/auth_providers.dart';

/// Bilingual Email/Password sign-in screen for gateway operators and admins.
///
/// Clears password from memory on submission and never logs credentials.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.clear();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    _passwordController.clear();

    final ok = await ref
        .read(signInControllerProvider.notifier)
        .signIn(email: email, password: password);
    if (ok && mounted) {
      context.goNamed(AppRoutes.gatewayConsoleName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colorScheme;
    final formState = ref.watch(signInControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.signInTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(Icons.lock_outline, size: 40, color: colors.primary),
                      const SizedBox(height: 12),
                      Text(
                        l10n.signInSubtitle,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        enableSuggestions: false,
                        enabled: !formState.isSubmitting,
                        decoration: InputDecoration(
                          labelText: l10n.adminEmailLabel,
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        enabled: !formState.isSubmitting,
                        decoration: InputDecoration(
                          labelText: l10n.adminPasswordLabel,
                          prefixIcon: const Icon(Icons.password_outlined),
                        ),
                        onSubmitted: (_) => _submit(),
                      ),
                      if (formState.errorCode != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          '${l10n.errorTitle}: ${formState.errorCode}',
                          style: context.textTheme.bodySmall?.copyWith(
                            color: colors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: formState.isSubmitting ? null : _submit,
                        icon: formState.isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.login),
                        label: Text(l10n.signInButtonLabel),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
