import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppShellMode { merchant, supplier }

final appShellModeProvider = StateProvider<AppShellMode>((ref) => AppShellMode.merchant);

final canSwitchShellProvider = Provider<bool>((ref) {
  // Set from auth session in shell_gate; default false until login.
  return ref.watch(_canSupplierFlagProvider);
});

final _canSupplierFlagProvider = StateProvider<bool>((ref) => false);

void syncCanSupplier(WidgetRef ref, bool canSupplier) {
  ref.read(_canSupplierFlagProvider.notifier).state = canSupplier;
  if (!canSupplier && ref.read(appShellModeProvider) == AppShellMode.supplier) {
    ref.read(appShellModeProvider.notifier).state = AppShellMode.merchant;
  }
}
