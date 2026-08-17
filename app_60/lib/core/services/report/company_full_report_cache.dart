import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Local cache for server-downloaded company full reports.
/// Only readable when the current session still has download ACL + same company.
class CompanyFullReportCache {
  CompanyFullReportCache._();

  static const _prefix = 'company_full_report_v1_';

  static String _key(String companyId, String period, String dateKey) =>
      '$_prefix${companyId}_${period}_$dateKey';

  static Future<void> save(
    SharedPreferences prefs, {
    required String companyId,
    required String period,
    required String dateKey,
    required String sessionUserId,
    required Map<String, dynamic> payload,
  }) async {
    final cid = companyId.trim();
    if (cid.isEmpty || sessionUserId.trim().isEmpty) {
      return;
    }
    final stored = Map<String, dynamic>.from(payload)
      ..['companyId'] = cid
      ..['period'] = period
      ..['dateKey'] = dateKey
      ..['sessionUserId'] = sessionUserId.trim()
      ..['cachedAt'] = DateTime.now().toUtc().toIso8601String();
    await prefs.setString(_key(cid, period, dateKey), jsonEncode(stored));
  }

  static Map<String, dynamic>? load(
    SharedPreferences prefs, {
    required String companyId,
    required String period,
    required String dateKey,
    required String sessionUserId,
    required bool canDownloadFullReport,
  }) {
    if (!canDownloadFullReport) {
      return null;
    }
    final cid = companyId.trim();
    if (cid.isEmpty) {
      return null;
    }
    final raw = prefs.getString(_key(cid, period, dateKey));
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final map = jsonDecode(raw);
      if (map is! Map) {
        return null;
      }
      final data = Map<String, dynamic>.from(map);
      if (data['companyId']?.toString() != cid) {
        return null;
      }
      if (data['sessionUserId']?.toString() != sessionUserId.trim()) {
        return null;
      }
      return data;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearAll(SharedPreferences prefs) async {
    final keys = prefs.getKeys().where((k) => k.startsWith(_prefix)).toList(growable: false);
    for (final key in keys) {
      await prefs.remove(key);
    }
  }
}
