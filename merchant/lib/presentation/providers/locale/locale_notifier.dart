import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/receipt_strings.dart';

class LocaleSettings {
  final AppLocale ui;
  /// When null, receipt follows [ui].
  final AppLocale? receiptOverride;
  /// When null, menu display follows [ui].
  final AppLocale? menuOverride;

  const LocaleSettings({
    required this.ui,
    this.receiptOverride,
    this.menuOverride,
  });

  AppLocale get receiptLocale => receiptOverride ?? ui;

  AppLocale get menuLocale => menuOverride ?? ui;

  bool get receiptFollowsUi => receiptOverride == null;

  bool get menuFollowsUi => menuOverride == null;

  LocaleSettings copyWith({
    AppLocale? ui,
    AppLocale? receiptOverride,
    AppLocale? menuOverride,
    bool clearReceiptOverride = false,
    bool clearMenuOverride = false,
  }) {
    return LocaleSettings(
      ui: ui ?? this.ui,
      receiptOverride:
          clearReceiptOverride ? null : receiptOverride ?? this.receiptOverride,
      menuOverride:
          clearMenuOverride ? null : menuOverride ?? this.menuOverride,
    );
  }
}

class LocaleController extends StateNotifier<LocaleSettings> {
  LocaleController(this._prefs, {Future<void> Function(String locale)? onUiLocaleChanged})
      : _onUiLocaleChanged = onUiLocaleChanged,
        super(_read(_prefs));

  final SharedPreferences _prefs;
  final Future<void> Function(String locale)? _onUiLocaleChanged;

  static LocaleSettings _read(SharedPreferences prefs) {
    final ui = AppLocale.fromCode(prefs.getString(LocalePrefs.ui));
    final receiptRaw = prefs.getString(LocalePrefs.receipt);
    final menuRaw = prefs.getString(LocalePrefs.menu);

    AppLocale? receiptOverride;
    if (receiptRaw != null &&
        receiptRaw.isNotEmpty &&
        receiptRaw != LocalePrefs.receiptFollow) {
      receiptOverride = AppLocale.fromCode(receiptRaw);
    }

    AppLocale? menuOverride;
    if (menuRaw != null &&
        menuRaw.isNotEmpty &&
        menuRaw != LocalePrefs.menuFollow) {
      menuOverride = AppLocale.fromCode(menuRaw);
    }

    return LocaleSettings(
      ui: ui,
      receiptOverride: receiptOverride,
      menuOverride: menuOverride,
    );
  }

  Future<void> setUiLocale(AppLocale locale) async {
    await _prefs.setString(LocalePrefs.ui, locale.languageCode);
    state = state.copyWith(ui: locale);
    final report = _onUiLocaleChanged;
    if (report != null) {
      unawaited(report(locale.languageCode));
    }
  }

  Future<void> setReceiptFollowUi() async {
    await _prefs.setString(LocalePrefs.receipt, LocalePrefs.receiptFollow);
    state = state.copyWith(clearReceiptOverride: true);
  }

  Future<void> setReceiptLocale(AppLocale locale) async {
    await _prefs.setString(LocalePrefs.receipt, locale.languageCode);
    state = state.copyWith(receiptOverride: locale);
  }

  Future<void> setMenuFollowUi() async {
    await _prefs.setString(LocalePrefs.menu, LocalePrefs.menuFollow);
    state = state.copyWith(clearMenuOverride: true);
  }

  Future<void> setMenuLocale(AppLocale locale) async {
    await _prefs.setString(LocalePrefs.menu, locale.languageCode);
    state = state.copyWith(menuOverride: locale);
  }
}

final localeControllerProvider =
    StateNotifierProvider<LocaleController, LocaleSettings>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocaleController(
    prefs,
    onUiLocaleChanged: (code) async {
      if (!AppConfig.isApiConfigured) return;
      try {
        final session = await ref.read(authLocalDatasourceProvider).getSession();
        if (session == null || session.isExpired) return;
        await ref.read(appsScriptApiClientProvider).post({
          'action': 'setUiLocale',
          'token': session.token,
          'uiLocale': code,
        });
      } catch (_) {
        // Next login / validateSession will retry.
      }
    },
  );
});

final appStringsProvider = Provider<AppStrings>((ref) {
  return AppStrings.of(ref.watch(localeControllerProvider).ui);
});

final receiptStringsProvider = Provider<ReceiptStrings>((ref) {
  return ReceiptStrings.of(ref.watch(localeControllerProvider).receiptLocale);
});

/// Locale used to resolve Sheet menu names (`zh:|en:|lo:|th:`).
final menuLocaleProvider = Provider<AppLocale>((ref) {
  return ref.watch(localeControllerProvider).menuLocale;
});
