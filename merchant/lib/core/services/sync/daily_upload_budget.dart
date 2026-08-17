import 'package:shared_preferences/shared_preferences.dart';

import '../../config/sync_policy.dart';

/// Client-side daily upload counter (UTC day). Server also enforces the same cap.
class DailyUploadBudget {
  final SharedPreferences _prefs;

  DailyUploadBudget(this._prefs);

  String get _todayUtc => DateTime.now().toUtc().toIso8601String().substring(0, 10);

  int get used {
    _rollDayIfNeeded();
    return _prefs.getInt(SyncPolicy.prefsDailyUploadCount) ?? 0;
  }

  int get remaining => (SyncPolicy.dailyUploadLimit - used).clamp(0, SyncPolicy.dailyUploadLimit);

  bool get isExhausted => remaining <= 0;

  void _rollDayIfNeeded() {
    final today = _todayUtc;
    if (_prefs.getString(SyncPolicy.prefsDailyUploadDay) == today) {
      return;
    }
    _prefs.setString(SyncPolicy.prefsDailyUploadDay, today);
    _prefs.setInt(SyncPolicy.prefsDailyUploadCount, 0);
  }

  Future<void> recordSuccess() async {
    _rollDayIfNeeded();
    await _prefs.setInt(SyncPolicy.prefsDailyUploadCount, used + 1);
  }

  /// Next UTC midnight — used to defer queue retries after hitting the cap.
  static DateTime nextUtcMidnight() {
    final now = DateTime.now().toUtc();
    return DateTime.utc(now.year, now.month, now.day).add(const Duration(days: 1));
  }
}
