import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/admin_api_client.dart';
import '../l10n/l10n.dart';
import '../printer/admin_printer_profile.dart';

/// App-wide session + server config. Simple ChangeNotifier to avoid extra deps.
class AppState extends ChangeNotifier {
  AppState({String? baseUrl}) : _baseUrl = baseUrl ?? compiledBaseUrl {
    _client = AdminApiClient(baseUrl: _baseUrl);
  }

  /// 打包装进 Server 地址，登录不用填。
  /// 本机默认 localhost；上线：`--dart-define=ADMIN_BASE_URL=http://<5.0-vm>:8090`
  static const compiledBaseUrl = String.fromEnvironment(
    'ADMIN_BASE_URL',
    defaultValue: 'http://127.0.0.1:8090',
  );
  static const _prefsToken = 'admin.token';
  static const _prefsUiLocale = 'admin.uiLocale';
  static const _prefsReceiptLocale = 'admin.receiptLocale';
  static const _prefsMenuLocale = 'admin.menuLocale';
  static const _prefsPrinterName = 'admin.printerName';
  static const _prefsPrinterHost = 'admin.printerHost';
  static const _prefsPrinterProfile = 'admin.printerProfile';

  String _baseUrl;
  late AdminApiClient _client;
  AdminIdentity? _identity;
  bool _restoring = true;
  String _uiLocale = 'zh';
  String _receiptLocale = 'zh';
  String _menuLocale = 'zh';
  String _printerName = '';
  String _printerHost = '';
  AdminPrinterProfile? _printerProfile;

  String get baseUrl => _baseUrl;
  AdminApiClient get client => _client;
  AdminIdentity? get identity => _identity;
  bool get isLoggedIn => _identity != null && _client.token != null;
  bool get restoring => _restoring;
  String get uiLocale => _uiLocale;
  String get receiptLocale => _receiptLocale;
  String get menuLocale => _menuLocale;
  String get printerName => _printerProfile?.name ?? _printerName;
  String get printerHost => _printerProfile?.hostPort ?? _printerHost;
  AdminPrinterProfile? get printerProfile => _printerProfile;

  String t(String key, {String? fallback, Map<String, String>? args}) {
    var s = L10n.t(_uiLocale, key, fallback: fallback);
    if (args != null) {
      for (final e in args.entries) {
        s = s.replaceAll('{${e.key}}', e.value);
      }
    }
    return s;
  }

  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(const Duration(seconds: 8));
      final token = prefs.getString(_prefsToken);
      if (token != null && token.isNotEmpty) {
        _client.token = token;
        try {
          _identity = await _client.me().timeout(const Duration(seconds: 12));
        } catch (_) {
          _client.token = null;
          _identity = null;
          await prefs.remove(_prefsToken);
        }
      }
      _uiLocale = _localeOrZh(prefs.getString(_prefsUiLocale));
      _receiptLocale = _localeOrZh(prefs.getString(_prefsReceiptLocale));
      _menuLocale = _localeOrZh(prefs.getString(_prefsMenuLocale));
      _printerName = prefs.getString(_prefsPrinterName) ?? '';
      _printerHost = prefs.getString(_prefsPrinterHost) ?? '';
      _printerProfile = _readPrinterProfile(prefs);
    } catch (_) {
      _client.token = null;
      _identity = null;
    } finally {
      _restoring = false;
      notifyListeners();
    }
  }

  static String _localeOrZh(String? raw) {
    final v = (raw ?? '').trim();
    return L10n.locales.containsKey(v) ? v : 'zh';
  }

  Future<void> setUiLocale(String value) async {
    _uiLocale = _localeOrZh(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsUiLocale, value);
    notifyListeners();
  }

  Future<void> setReceiptLocale(String value) async {
    _receiptLocale = _localeOrZh(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsReceiptLocale, value);
    notifyListeners();
  }

  Future<void> setMenuLocale(String value) async {
    _menuLocale = _localeOrZh(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsMenuLocale, value);
    notifyListeners();
  }

  Future<void> setPrinter({required String name, required String host}) async {
    final profile = host.trim().isEmpty
        ? null
        : AdminPrinterProfile.networkLegacy(name: name, hostPort: host);
    await setPrinterProfile(profile);
  }

  Future<void> setPrinterProfile(AdminPrinterProfile? profile) async {
    _printerProfile = profile;
    _printerName = profile?.name ?? '';
    _printerHost = profile?.hostPort ?? '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsPrinterName, _printerName);
    await prefs.setString(_prefsPrinterHost, _printerHost);
    if (profile == null) {
      await prefs.remove(_prefsPrinterProfile);
    } else {
      await prefs.setString(_prefsPrinterProfile, jsonEncode(profile.toJson()));
    }
    notifyListeners();
  }

  AdminPrinterProfile? _readPrinterProfile(SharedPreferences prefs) {
    final raw = prefs.getString(_prefsPrinterProfile);
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return AdminPrinterProfile.fromJson(decoded);
        }
        if (decoded is Map) {
          return AdminPrinterProfile.fromJson(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {}
    }
    if (_printerHost.trim().isNotEmpty) {
      return AdminPrinterProfile.networkLegacy(name: _printerName, hostPort: _printerHost);
    }
    return null;
  }

  /// Admin console always records real data (never testMode).
  Future<void> login({
    required String phone,
    required String password,
  }) async {
    _identity = await _client.login(phone: phone, password: password, testMode: false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsToken, _client.token ?? '');
    notifyListeners();
  }

  Future<void> logout() async {
    await _client.logout();
    _identity = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsToken);
    notifyListeners();
  }
}
