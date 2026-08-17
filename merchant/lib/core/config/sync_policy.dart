/// Automatic ledger upload / local retention policy (no manual sync).
abstract final class SyncPolicy {
  /// Fallback batch size for the hourly timer when not forcing a sync.
  /// Local writes trigger background ledger upload immediately (see SyncNotifier).
  static const int batchSize = 20;

  /// Periodic full auto-sync interval (ledgers + menu).
  static const Duration autoSyncInterval = Duration(hours: 1);

  /// Soft cap per user per UTC day for sale + expense uploads.
  static const int dailyUploadLimit = 2000;

  /// @deprecated Prefer [localRetentionCutoffLocal]. Kept for docs/search.
  /// Old rule was 7 days; now month-based (see below).
  static const Duration localSyncedRetention = Duration(days: 31);

  /// Day-of-month (local) on/after which previous month synced ledgers are purged.
  /// Day 1 keeps previous month so merchants can still open 月报 on the 1st.
  static const int purgePreviousMonthFromDay = 2;

  static const String prefsLastAutoSyncAt = 'sync_last_auto_at_ms';
  static const String prefsDailyUploadDay = 'sync_daily_upload_day';
  static const String prefsDailyUploadCount = 'sync_daily_upload_count';
  static const String prefsLastLedgerCleanupDay = 'sync_ledger_cleanup_day';

  /// Local-time cutoff: synced rows with createdAt < cutoff may be deleted.
  ///
  /// - On day 1 of month: keep previous month + current month
  ///   → cutoff = first day of previous month 00:00 local
  /// - On day ≥ [purgePreviousMonthFromDay]: keep current month only
  ///   → cutoff = first day of current month 00:00 local
  static DateTime localRetentionCutoffLocal([DateTime? nowLocal]) {
    final now = nowLocal ?? DateTime.now();
    final local = DateTime(now.year, now.month, now.day, now.hour, now.minute, now.second);
    if (local.day >= purgePreviousMonthFromDay) {
      return DateTime(local.year, local.month, 1);
    }
    // Day 1: start of previous month
    final thisMonthStart = DateTime(local.year, local.month, 1);
    return DateTime(thisMonthStart.year, thisMonthStart.month - 1, 1);
  }
}
