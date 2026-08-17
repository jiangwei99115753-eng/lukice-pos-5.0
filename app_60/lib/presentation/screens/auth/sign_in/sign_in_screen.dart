import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/app_brand.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/themes/app_sizes.dart';
import '../../../providers/auth/auth_notifier.dart';
import '../../../providers/locale/locale_notifier.dart';
import '../../../widgets/brand_mark.dart';
import '../../../widgets/locale_toggle_button.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final notifier = ref.read(authNotifierProvider.notifier);
    await notifier.signIn(
      phone: _phoneController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final s = ref.watch(appStringsProvider);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            const Align(
              alignment: Alignment.topRight,
              child: LocaleToggleButton(),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.paddingLarge),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.paddingLarge),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _SignInHeader(),
                            const SizedBox(height: AppSizes.paddingLarge),
                            if (!AppConfig.isApiConfigured) ...[
                              const _ConfigurationWarning(),
                              const SizedBox(height: AppSizes.padding),
                            ],
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.text,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.username],
                              decoration: InputDecoration(
                                labelText: s.accountPhone,
                                prefixIcon: const Icon(Icons.person_outline),
                              ),
                              validator: (value) {
                                final phone = value?.trim() ?? '';
                                if (phone.length < 5) {
                                  return s.enterValidAccount;
                                }

                                return null;
                              },
                            ),
                            const SizedBox(height: AppSizes.padding),
                            _PasswordField(
                              controller: _passwordController,
                              onSubmitted: (_) => _submit(),
                            ),
                            if (authState.error != null) ...[
                              const SizedBox(height: AppSizes.padding),
                              Text(
                                authState.error!,
                                style: TextStyle(color: Theme.of(context).colorScheme.error),
                              ),
                            ],
                            if (authState.infoMessage != null) ...[
                              const SizedBox(height: AppSizes.padding),
                              Text(
                                authState.infoMessage!,
                                style: TextStyle(color: Theme.of(context).colorScheme.primary),
                              ),
                            ],
                            const SizedBox(height: AppSizes.paddingLarge),
                            if (!authState.hideSignIn)
                              FilledButton(
                                onPressed: authState.isLoading || !AppConfig.isApiConfigured
                                    ? null
                                    : _submit,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: AppSizes.paddingSmall),
                                  child: authState.isLoading
                                      ? const SizedBox.square(
                                          dimension: 20,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : Text(s.signIn),
                                ),
                              ),
                            if (authState.hideSignIn) ...[
                              Text(
                                s.signInDisabled,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Theme.of(context).colorScheme.error),
                              ),
                            ],
                            if (authState.isDeviceLocked && AppConfig.isApiConfigured) ...[
                              const SizedBox(height: AppSizes.padding),
                              OutlinedButton(
                                onPressed: authState.isLoading
                                    ? null
                                    : () => ref.read(authNotifierProvider.notifier).requestDeviceUnlock(),
                                child: Text(
                                  authState.unlockRequestPending
                                      ? s.resubmitUnlock
                                      : s.requestUnlock,
                                ),
                              ),
                              const SizedBox(height: AppSizes.paddingSmall),
                              TextButton(
                                onPressed: authState.isLoading
                                    ? null
                                    : () =>
                                        ref.read(authNotifierProvider.notifier).checkDeviceUnlockStatus(),
                                child: Text(s.checkUnlockStatus),
                              ),
                              const SizedBox(height: AppSizes.paddingSmall),
                              Text(
                                s.unlockHint,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.outline,
                                    ),
                              ),
                            ],
                            const SizedBox(height: AppSizes.padding),
                            Text(
                              s.offlineAuthHint,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context).colorScheme.outline,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignInHeader extends ConsumerWidget {
  const _SignInHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    return Column(
      children: [
        const BrandMark(radius: 30),
        const SizedBox(height: AppSizes.padding),
        Text(
          kAppDisplayName,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppSizes.paddingSmall),
        Text(
          s.signInWithPhone,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
        ),
      ],
    );
  }
}

class _ConfigurationWarning extends ConsumerWidget {
  const _ConfigurationWarning();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    return Container(
      padding: const EdgeInsets.all(AppSizes.padding),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Text(
        s.gasUrlNotConfigured,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
    );
  }
}

class _PasswordField extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;

  const _PasswordField({
    required this.controller,
    required this.onSubmitted,
  });

  @override
  ConsumerState<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends ConsumerState<_PasswordField> {
  bool _isObscured = true;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    return TextFormField(
      controller: widget.controller,
      obscureText: _isObscured,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.password],
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: s.password,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          onPressed: () {
            setState(() {
              _isObscured = !_isObscured;
            });
          },
          icon: Icon(_isObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined),
        ),
      ),
      validator: (value) {
        if ((value ?? '').length < 6) {
          return s.passwordMinLength;
        }

        return null;
      },
    );
  }
}
