import 'package:shared_preferences/shared_preferences.dart';

import '../../config/sync_policy.dart';
import '../database/database_service.dart';

/// Silently delete synced local sales/expenses/fx older than the month-retention
/// window (keep current month; purge previous month from the 2nd).
class LocalLedgerCleanupService {
  LocalLedgerCleanupService._();

  static Future<void> runIfDue(SharedPreferences prefs) async {
    try {
      final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
      if (prefs.getString(SyncPolicy.prefsLastLedgerCleanupDay) == today) {
        return;
      }

      await purgeExpiredSynced();
      await prefs.setString(SyncPolicy.prefsLastLedgerCleanupDay, today);
    } catch (_) {
      // Silent by design.
    }
  }

  static Future<int> purgeExpiredSynced() async {
    // createdAt is stored UTC ISO; cutoff is local calendar midnight → UTC.
    final cutoffIso = SyncPolicy.localRetentionCutoffLocal().toUtc().toIso8601String();
    final db = DatabaseService.instance.database;

    return db.transaction((txn) async {
      final saleRows = await txn.query(
        'SalesLedger',
        columns: ['id'],
        where: "syncStatus = 'synced' AND createdAt < ?",
        whereArgs: [cutoffIso],
      );
      final saleIds = saleRows.map((row) => row['id'] as String).toList(growable: false);
      for (final id in saleIds) {
        await txn.delete('SalesLedgerItem', where: 'ledgerId = ?', whereArgs: [id]);
        await txn.delete('SyncQueue', where: "entityType = 'sale' AND entityId = ?", whereArgs: [id]);
        await txn.delete('SalesLedger', where: 'id = ?', whereArgs: [id]);
      }

      final expenseRows = await txn.query(
        'ExpenseLedger',
        columns: ['id'],
        where: "syncStatus = 'synced' AND createdAt < ?",
        whereArgs: [cutoffIso],
      );
      final expenseIds = expenseRows.map((row) => row['id'] as String).toList(growable: false);
      for (final id in expenseIds) {
        await txn.delete('SyncQueue', where: "entityType = 'expense' AND entityId = ?", whereArgs: [id]);
        await txn.delete('ExpenseLedger', where: 'id = ?', whereArgs: [id]);
      }

      var removed = saleIds.length + expenseIds.length;

      try {
        final fxRows = await txn.query(
          'FxExchangeLedger',
          columns: ['id'],
          where: "syncStatus = 'synced' AND createdAt < ?",
          whereArgs: [cutoffIso],
        );
        final fxIds = fxRows.map((row) => row['id'] as String).toList(growable: false);
        for (final id in fxIds) {
          await txn.delete(
            'SyncQueue',
            where: "entityType = 'fx_exchange' AND entityId = ?",
            whereArgs: [id],
          );
          await txn.delete('FxExchangeLedger', where: 'id = ?', whereArgs: [id]);
        }
        removed += fxIds.length;
      } catch (_) {
        // Table may not exist until DB migration v18.
      }

      return removed;
    });
  }
}
