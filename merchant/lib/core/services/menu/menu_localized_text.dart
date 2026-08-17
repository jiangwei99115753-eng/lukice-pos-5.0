import '../../l10n/app_locale.dart';

/// Resolve multilingual menu cells written as:
/// `zh:热干面|en:Hot dry noodle|lo:…|th:…`
///
/// Plain text (no language-tagged segments) is returned unchanged.
///
/// Sheet names are seeded in **zh / en / lo / th** only. UI may be fr / vi / ko —
/// those fall through to **English**, never throw.
abstract final class MenuLocalizedText {
  static final _segment = RegExp(r'^\s*([a-zA-Z]{2,8})\s*:\s*(.*)\s*$');

  /// Languages we actually put on Menu sheet product names.
  static const menuSeedLocales = {'zh', 'en', 'lo', 'th'};

  static const _langCodes = {
    'en',
    'zh',
    'lo',
    'th',
    'fr',
    'vi',
    'ko',
    'cn',
    'lao',
  };

  /// Parse tagged map; empty if [raw] is not in tagged format.
  static Map<String, String> parseMap(String? raw) {
    try {
      final text = (raw ?? '').trim();
      if (text.isEmpty) {
        return const {};
      }

      final parts = text.contains('|') ? text.split('|') : [text];
      final map = <String, String>{};
      for (final part in parts) {
        final m = _segment.firstMatch(part.trim());
        if (m == null) {
          continue;
        }
        final code = m.group(1)!.toLowerCase();
        if (!_langCodes.contains(code)) {
          continue;
        }
        final value = m.group(2)!.trim();
        if (value.isEmpty) {
          continue;
        }
        map[_normalizeCode(code)] = value;
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  static String _normalizeCode(String code) {
    return switch (code) {
      'cn' => 'zh',
      'lao' => 'lo',
      _ => code,
    };
  }

  /// Display text for [locale].
  ///
  /// Prefer the UI/menu locale when it is a seed language (zh/en/lo/th).
  /// Otherwise (fr / vi / ko / unknown) → **en**, then zh → lo → th → first tag → raw.
  /// Never throws.
  static String resolve(String? raw, AppLocale locale) {
    try {
      final text = (raw ?? '').trim();
      if (text.isEmpty) {
        return '';
      }
      final map = parseMap(text);
      if (map.isEmpty) {
        return text;
      }

      final preferred = locale.languageCode;
      final chain = <String>[
        // Only ask for preferred when the sheet is expected to have that tag.
        if (menuSeedLocales.contains(preferred)) preferred,
        'en',
        'zh',
        'lo',
        'th',
      ];
      final seen = <String>{};
      for (final code in chain) {
        if (!seen.add(code)) {
          continue;
        }
        final hit = map[code];
        if (hit != null && hit.isNotEmpty) {
          return hit;
        }
      }
      // Malformed / missing en: still show something.
      final en = map['en'];
      if (en != null && en.isNotEmpty) {
        return en;
      }
      return map.values.first;
    } catch (_) {
      final text = (raw ?? '').trim();
      return text.isEmpty ? '' : text;
    }
  }

  /// All language variants (for search). Never throws.
  static String searchBlob(String? raw) {
    try {
      final text = (raw ?? '').trim();
      if (text.isEmpty) {
        return '';
      }
      final map = parseMap(text);
      if (map.isEmpty) {
        return text.toLowerCase();
      }
      return map.values.map((v) => v.toLowerCase()).join(' ');
    } catch (_) {
      return (raw ?? '').trim().toLowerCase();
    }
  }
}
