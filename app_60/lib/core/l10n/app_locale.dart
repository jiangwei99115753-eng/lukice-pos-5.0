import 'package:flutter/material.dart' show Locale;

/// App UI / receipt / menu language codes.
enum AppLocale {
  en,
  zh,
  lo,
  th,
  fr,
  vi,
  ko;

  String get languageCode => name;

  String get nativeLabel => switch (this) {
        AppLocale.en => 'English',
        AppLocale.zh => '中文',
        AppLocale.lo => 'ພາສາລາວ',
        AppLocale.th => 'ภาษาไทย',
        AppLocale.fr => 'Français',
        AppLocale.vi => 'Tiếng Việt',
        AppLocale.ko => '한국어',
      };

  Locale get asLocale => Locale(languageCode);

  static const supported = AppLocale.values;

  static AppLocale fromCode(String? raw) {
    final code = (raw ?? '').trim().toLowerCase();
    return switch (code) {
      'zh' || 'zh-cn' || 'zh_cn' || 'cn' => AppLocale.zh,
      'lo' || 'lao' => AppLocale.lo,
      'th' || 'th-th' || 'th_th' || 'thai' => AppLocale.th,
      'fr' || 'fr-fr' || 'fr_fr' => AppLocale.fr,
      'vi' || 'vi-vn' || 'vi_vn' || 'vn' => AppLocale.vi,
      'ko' || 'ko-kr' || 'ko_kr' || 'kr' => AppLocale.ko,
      'en' || 'en-us' || 'en_us' => AppLocale.en,
      _ => AppLocale.en,
    };
  }
}

/// SharedPreferences keys for language.
abstract final class LocalePrefs {
  static const ui = 'app_ui_locale';
  /// `follow` (default) or an [AppLocale.languageCode].
  static const receipt = 'app_receipt_locale';
  /// `follow` (default = follow UI) or an [AppLocale.languageCode].
  static const menu = 'app_menu_locale';
  static const receiptFollow = 'follow';
  static const menuFollow = 'follow';
}
