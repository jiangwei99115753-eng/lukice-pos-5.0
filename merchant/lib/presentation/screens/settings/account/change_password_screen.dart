import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/app_providers.dart';
import '../../../../core/themes/app_sizes.dart';
import '../../../../domain/usecases/auth_usecases.dart';
import '../../../../domain/usecases/params/change_password_params.dart';
import '../../../providers/locale/locale_notifier.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final repository = ref.read(authRepositoryProvider);
    final result = await ChangePasswordUsecase(repository).call(
      ChangePasswordParams(
        currentPassword: _currentController.text,
        newPassword: _newController.text.trim(),
      ),
    );

    if (!mounted) {
      return;
    }

    if (result.isFailure) {
      setState(() {
        _isSaving = false;
        _error = result.error;
      });
      return;
    }

    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ref.read(appStringsProvider).passwordUpdated)),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.changePassword)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.paddingLarge),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.paddingLarge),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        s.changePasswordHint,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                      ),
                      const SizedBox(height: AppSizes.paddingLarge),
                      TextFormField(
                        controller: _currentController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: s.currentPassword,
                          prefixIcon: const Icon(Icons.lock_outline),
                        ),
                        validator: (value) => (value ?? '').isEmpty ? s.enterCurrentPassword : null,
                      ),
                      const SizedBox(height: AppSizes.padding),
                      TextFormField(
                        controller: _newController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: s.newPassword,
                          prefixIcon: const Icon(Icons.password_outlined),
                        ),
                        validator: (value) =>
                            (value ?? '').trim().length < 6 ? s.newPasswordMin6 : null,
                      ),
                      const SizedBox(height: AppSizes.padding),
                      TextFormField(
                        controller: _confirmController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: s.confirmNewPassword,
                          prefixIcon: const Icon(Icons.password_outlined),
                        ),
                        validator: (value) {
                          if ((value ?? '').trim() != _newController.text.trim()) {
                            return s.passwordsDoNotMatch;
                          }
                          return null;
                        },
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: AppSizes.padding),
                        Text(
                          _error!,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ],
                      const SizedBox(height: AppSizes.paddingLarge),
                      FilledButton.icon(
                        onPressed: _isSaving ? null : _submit,
                        icon: _isSaving
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(s.saveNewPassword),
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
