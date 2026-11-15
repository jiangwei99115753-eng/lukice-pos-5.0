import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/di/app_providers.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/constants/app_support.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/desktop/desktop_window_service.dart';
import '../../../core/themes/app_sizes.dart';
import '../../../domain/entities/app_user_entity.dart';
import '../../providers/auth/auth_notifier.dart';
import '../../providers/exchange_rates/exchange_rates_notifier.dart';
import '../../providers/expenses/expenses_notifier.dart';
import '../../providers/locale/locale_notifier.dart';
import '../../providers/menu/menu_notifier.dart';
import '../../providers/restaurant/restaurant_floor_notifier.dart';
import '../../providers/settlement/settlement_notifier.dart';
import '../../providers/sync/sync_notifier.dart';
import '../../providers/transactions/transactions_notifier.dart';
import 'printer/receipt_preview_dialog.dart';
import 'update/check_update_dialog.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStringsProvider);
    final localeSettings = ref.watch(localeControllerProvider);
    final authState = ref.watch(authNotifierProvider);
    final syncState = ref.watch(syncNotifierProvider);
    final user = authState.session?.user;
    final pendingUpload =
        (syncState.status?.pendingSales ?? 0) + (syncState.status?.pendingExpenses ?? 0);
    final failedUpload = syncState.status?.failedItems ?? 0;
    final isPosAdmin = user?.isPosAdmin == true;
    final canManageUsers = isPosAdmin || user?.isMerchantAdmin == true;

    return Scaffold(
      appBar: AppBar(title: Text(s.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.padding),
        children: [
          _SettingsCard(
            icon: Icons.account_circle_outlined,
            title: user?.displayName ?? s.currentUser,
            subtitle: user == null
                ? s.notSignedIn
                : '${user.phone} · ${_roleLabel(s, user)}'
                    '${user.jobTitle.isNotEmpty ? ' · ${user.jobTitle}' : ''}'
                    ' · ${user.posMode.jsonValue}',
          ),
          const SizedBox(height: AppSizes.padding),
          _SettingsCard(
            icon: Icons.cloud_sync_outlined,
            title: s.dataSync,
            subtitle: s.dataSyncSubtitle(pendingUpload, failedUpload),
            onTap: () => context.push(AppRoutes.syncSettings),
          ),
          const SizedBox(height: AppSizes.padding),
          _SettingsCard(
            icon: Icons.language,
            title: s.languageManagement,
            subtitle: '${s.language}: ${localeSettings.ui.nativeLabel}'
                ' · ${s.receiptLanguage}: ${localeSettings.receiptFollowsUi ? s.receiptLanguageFollowUi : localeSettings.receiptLocale.nativeLabel}'
                ' · ${s.menuLanguage}: ${localeSettings.menuFollowsUi ? s.menuLanguageFollowUi : localeSettings.menuLocale.nativeLabel}',
            onTap: () => _openLanguageManagement(context, ref),
          ),
          // 仅 POS admin：商户 admin / 员工的模式在开户时写死 Users.posMode。
          if (isPosAdmin) ...[
            const SizedBox(height: AppSizes.padding),
            _SettingsCard(
              icon: Icons.apps_outlined,
              title: s.appMenu,
              subtitle: user!.posMode == PosMode.restaurant
                  ? s.appMenuRestaurant
                  : s.appMenuRetail,
              onTap: () async {
                final next = user.posMode == PosMode.restaurant
                    ? PosMode.retail
                    : PosMode.restaurant;
                await ref.read(authNotifierProvider.notifier).setAdminPosMode(next);
                if (context.mounted) {
                  context.go(AppRoutes.pos);
                }
              },
            ),
          ],
          const SizedBox(height: AppSizes.padding),
          _SettingsCard(
            icon: Icons.lock_outline,
            title: s.changePassword,
            subtitle: s.changePassword,
            onTap: () => context.push(AppRoutes.changePassword),
          ),
          const SizedBox(height: AppSizes.padding),
          _SettingsCard(
            icon: Icons.badge_outlined,
            title: s.navTechnicians,
            subtitle: s.technicianSettingsSubtitle,
            onTap: () => context.push(AppRoutes.technicians),
          ),
          const SizedBox(height: AppSizes.padding),
          if (canManageUsers) ...[
            _SettingsCard(
              icon: Icons.receipt_long_outlined,
              title: s.receiptSample,
              subtitle: s.receiptSampleSubtitle,
              onTap: () => ReceiptPreviewDialog.show(context, ref: ref),
            ),
            const SizedBox(height: AppSizes.padding),
          ],
          _SettingsCard(
            icon: Icons.print_outlined,
            title: s.printer,
            subtitle: s.printerSubtitle,
            onTap: () => context.push(AppRoutes.printerSettings),
          ),
          if (DesktopWindowService.isDesktop) ...[
            const SizedBox(height: AppSizes.padding),
            _KioskModeTile(
              prefs: ref.read(sharedPreferencesProvider),
              title: s.kioskMode,
              subtitle: s.kioskModeSubtitle,
            ),
          ],
          const SizedBox(height: AppSizes.padding),
          _SettingsCard(
            icon: Icons.system_update_alt_outlined,
            title: s.checkUpdates,
            subtitle: s.checkUpdates,
            onTap: () => CheckUpdateDialog.show(context),
          ),
          if (isPosAdmin) ...[
            const SizedBox(height: AppSizes.padding),
            _SettingsCard(
              icon: Icons.tag_outlined,
              title: s.errorCodes,
              subtitle: s.errorCodesSubtitle,
              onTap: () => context.push(AppRoutes.errorCodes),
            ),
          ],
          if (isPosAdmin) ...[
            const SizedBox(height: AppSizes.padding),
            _SettingsCard(
              icon: Icons.delete_forever_outlined,
              title: s.clearLocalSales,
              subtitle: s.clearLocalSalesSubtitle,
              onTap: () => _clearLocalSales(context, ref),
            ),
          ],
          const SizedBox(height: AppSizes.padding),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              final info = snapshot.data;
              final versionLabel = info == null
                  ? s.loadingVersion
                  : s.versionLabel(info.version, info.buildNumber);

              return _SettingsCard(
                icon: Icons.info_outline,
                title: s.aboutTitle,
                subtitle:
                    '$versionLabel\n${s.contactLabel}: ${AppSupport.contactDisplay(authState.session?.supportWhatsapp)}',
                onTap: () async {
                  await Clipboard.setData(
                    const ClipboardData(text: AppSupport.whatsappNumber),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(s.whatsappCopied(AppSupport.whatsappNumber)),
                      ),
                    );
                  }
                },
              );
            },
          ),
          const SizedBox(height: AppSizes.paddingLarge),
          OutlinedButton.icon(
            onPressed: authState.isLoading
                ? null
                : () {
                    final notifier = ref.read(authNotifierProvider.notifier);
                    notifier.signOut();
                  },
            icon: const Icon(Icons.logout),
            label: Text(s.signOut),
          ),
        ],
      ),
    );
  }

  Future<void> _openLanguageManagement(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return Consumer(
          builder: (context, sheetRef, _) {
            final s = sheetRef.watch(appStringsProvider);
            final settings = sheetRef.watch(localeControllerProvider);
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.padding,
                      vertical: AppSizes.paddingSmall,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.language),
                        const SizedBox(width: AppSizes.paddingSmall),
                        Text(
                          s.languageManagement,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.translate_outlined),
                    title: Text(s.language),
                    subtitle: Text('${s.languageSubtitle} · ${settings.ui.nativeLabel}'),
                    onTap: () => _pickUiLanguage(context, sheetRef),
                  ),
                  ListTile(
                    leading: const Icon(Icons.receipt_outlined),
                    title: Text(s.receiptLanguage),
                    subtitle: Text(
                      '${s.receiptLanguageSubtitle} · ${settings.receiptFollowsUi ? s.receiptLanguageFollowUi : settings.receiptLocale.nativeLabel}',
                    ),
                    onTap: () => _pickReceiptLanguage(context, sheetRef),
                  ),
                  ListTile(
                    leading: const Icon(Icons.restaurant_menu_outlined),
                    title: Text(s.menuLanguage),
                    subtitle: Text(
                      '${s.menuLanguageSubtitle} · ${settings.menuFollowsUi ? s.menuLanguageFollowUi : settings.menuLocale.nativeLabel}',
                    ),
                    onTap: () => _pickMenuLanguage(context, sheetRef),
                  ),
                  const SizedBox(height: AppSizes.paddingSmall),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pickUiLanguage(BuildContext context, WidgetRef ref) async {
    final current = ref.read(localeControllerProvider).ui;
    final picked = await showDialog<AppLocale>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(ref.read(appStringsProvider).language),
        children: [
          for (final locale in AppLocale.supported)
            RadioListTile<AppLocale>(
              value: locale,
              groupValue: current,
              title: Text(locale.nativeLabel),
              onChanged: (value) => Navigator.pop(context, value),
            ),
        ],
      ),
    );
    if (picked != null) {
      await ref.read(localeControllerProvider.notifier).setUiLocale(picked);
    }
  }

  Future<void> _pickReceiptLanguage(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(localeControllerProvider);
    final s = ref.read(appStringsProvider);
    final picked = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(s.receiptLanguage),
        children: [
          RadioListTile<String>(
            value: LocalePrefs.receiptFollow,
            groupValue: settings.receiptFollowsUi
                ? LocalePrefs.receiptFollow
                : settings.receiptLocale.languageCode,
            title: Text(s.receiptLanguageFollowUi),
            onChanged: (value) => Navigator.pop(context, value),
          ),
          for (final locale in AppLocale.supported)
            RadioListTile<String>(
              value: locale.languageCode,
              groupValue: settings.receiptFollowsUi
                  ? LocalePrefs.receiptFollow
                  : settings.receiptLocale.languageCode,
              title: Text(locale.nativeLabel),
              onChanged: (value) => Navigator.pop(context, value),
            ),
        ],
      ),
    );
    if (picked == null) {
      return;
    }
    final controller = ref.read(localeControllerProvider.notifier);
    if (picked == LocalePrefs.receiptFollow) {
      await controller.setReceiptFollowUi();
    } else {
      await controller.setReceiptLocale(AppLocale.fromCode(picked));
    }
  }

  Future<void> _pickMenuLanguage(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(localeControllerProvider);
    final s = ref.read(appStringsProvider);
    final picked = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(s.menuLanguage),
        children: [
          RadioListTile<String>(
            value: LocalePrefs.menuFollow,
            groupValue: settings.menuFollowsUi
                ? LocalePrefs.menuFollow
                : settings.menuLocale.languageCode,
            title: Text(s.menuLanguageFollowUi),
            onChanged: (value) => Navigator.pop(context, value),
          ),
          for (final locale in AppLocale.supported)
            RadioListTile<String>(
              value: locale.languageCode,
              groupValue: settings.menuFollowsUi
                  ? LocalePrefs.menuFollow
                  : settings.menuLocale.languageCode,
              title: Text(locale.nativeLabel),
              onChanged: (value) => Navigator.pop(context, value),
            ),
        ],
      ),
    );
    if (picked == null) {
      return;
    }
    final controller = ref.read(localeControllerProvider.notifier);
    if (picked == LocalePrefs.menuFollow) {
      await controller.setMenuFollowUi();
    } else {
      await controller.setMenuLocale(AppLocale.fromCode(picked));
    }
  }

  String _roleLabel(AppStrings s, AppUserEntity user) {
    if (user.isPosAdmin) return s.rolePosAdmin;
    if (user.isMerchantAdmin) return s.roleMerchantAdmin;
    return s.roleStaff;
  }

  Future<void> _clearLocalSales(BuildContext context, WidgetRef ref) async {
    final s = ref.read(appStringsProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.clearLocalSalesConfirmTitle),
        content: Text(s.clearLocalSalesConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.clear),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }

    final result = await ref.read(salesRepositoryProvider).clearLocalSalesData();
    if (!context.mounted) {
      return;
    }
    if (result.isFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? s.clearFailed)),
      );
      return;
    }

    ref.invalidate(transactionsNotifierProvider);
    ref.invalidate(settlementNotifierProvider);
    ref.invalidate(restaurantFloorProvider);
    ref.invalidate(expensesNotifierProvider);
    ref.invalidate(exchangeRatesNotifierProvider);
    // Force reload if already watching.
    unawaited(ref.read(transactionsNotifierProvider.notifier).load());
    unawaited(ref.read(settlementNotifierProvider.notifier).load());
    unawaited(ref.read(restaurantFloorProvider.notifier).load());
    unawaited(ref.read(expensesNotifierProvider.notifier).load());
    // Refresh menu group “累计售出” from local ledger (now empty).
    unawaited(ref.read(menuNotifierProvider.notifier).reloadCached());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s.localSalesCleared)),
    );
  }
}

class _KioskModeTile extends StatefulWidget {
  final SharedPreferences prefs;
  final String title;
  final String subtitle;

  const _KioskModeTile({
    required this.prefs,
    required this.title,
    required this.subtitle,
  });

  @override
  State<_KioskModeTile> createState() => _KioskModeTileState();
}

class _KioskModeTileState extends State<_KioskModeTile> {
  late bool _enabled;

  @override
  void initState() {
    super.initState();
    _enabled = DesktopWindowService.readKioskEnabled(widget.prefs);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SwitchListTile(
        contentPadding: const EdgeInsets.all(AppSizes.padding),
        secondary: const Icon(Icons.fullscreen),
        title: Text(widget.title),
        subtitle: Text(widget.subtitle),
        value: _enabled,
        onChanged: (value) async {
          await DesktopWindowService.applyKioskMode(
            enabled: value,
            prefs: widget.prefs,
          );
          if (mounted) {
            setState(() => _enabled = value);
          }
        },
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(AppSizes.padding),
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        isThreeLine: subtitle.contains('\n'),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
      ),
    );
  }
}
