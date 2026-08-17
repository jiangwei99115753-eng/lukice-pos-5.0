import 'package:sqflite/sqflite.dart';

/// Wipes all POS business data on this device (any userId).
/// Used on account switch / install-id change so leftover ledgers cannot mix.
class LocalBusinessDataWiper {
  LocalBusinessDataWiper(this._database);

  final Database _database;

  Future<void> wipeAll() async {
    await _database.transaction((txn) async {
      await txn.delete('SalesLedgerItem');
      await txn.delete('SalesLedger');
      await txn.delete('OpenOrderItem');
      await txn.delete('OpenOrder');
      await txn.delete('SettlementLine');
      await txn.delete('SettlementBatch');
      await txn.delete('LocalProductSettlement');
      await txn.delete('ExpenseLedger');
      await txn.delete('FxExchangeLedger');
      await txn.delete('SyncQueue');
      await txn.delete('DailyOrderSequence');
      await txn.delete('UserMenuStats');
      await txn.delete('UserMenuPreference');
      await txn.delete('LocalProductPrice');
      await txn.delete('LocalProductStopSale');
      await txn.delete('VipCache');
      await txn.delete('Product');
      await txn.delete('MenuCategory');
      await txn.delete('MenuGroup');
      await txn.delete('SyncMetadata');
    });
  }
}
