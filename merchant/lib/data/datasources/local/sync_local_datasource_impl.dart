import 'package:sqflite/sqflite.dart';

import '../../models/sync_queue_item_model.dart';
import '../../models/sync_status_model.dart';
import '../interfaces/sync_datasource.dart';

class SyncLocalDatasourceImpl implements SyncLocalDatasource {
  static const _lastAttemptKey = 'sync.lastAttemptAt';
  static const _lastCompletedKey = 'sync.lastCompletedAt';

  final Database _database;

  SyncLocalDatasourceImpl(this._database);

  @override
  Future<SyncStatusModel> getStatus(String userId) async {
    final counts = await _database.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN entityType = 'sale' AND status = 'pending' THEN 1 ELSE 0 END), 0) AS pendingSales,
        COALESCE(SUM(CASE WHEN entityType = 'expense' AND status = 'pending' THEN 1 ELSE 0 END), 0) AS pendingExpenses,
        COALESCE(SUM(CASE WHEN status = 'failed' THEN 1 ELSE 0 END), 0) AS failedItems
      FROM SyncQueue
      WHERE userId = ?
      ''',
      [userId],
    );
    final metadataRows = await _database.query(
      'AppMetadata',
      columns: ['key', 'value'],
      where: 'key IN (?, ?)',
      whereArgs: [_lastAttemptKey, _lastCompletedKey],
    );
    final metadata = {
      for (final row in metadataRows) row['key'] as String: row['value'] as String,
    };
    final row = counts.single;

    return SyncStatusModel(
      pendingSales: (row['pendingSales'] as num).toInt(),
      pendingExpenses: (row['pendingExpenses'] as num).toInt(),
      failedItems: (row['failedItems'] as num).toInt(),
      lastAttemptAt: _parseDate(metadata[_lastAttemptKey]),
      lastCompletedAt: _parseDate(metadata[_lastCompletedKey]),
    );
  }

  @override
  Future<List<SyncQueueItemModel>> listFailedItems(String userId) async {
    final rows = await _database.query(
      'SyncQueue',
      where: "userId = ? AND status = 'failed'",
      whereArgs: [userId],
      orderBy: 'updatedAt DESC',
    );

    return rows.map(SyncQueueItemModel.fromDatabase).toList(growable: false);
  }

  @override
  Future<List<SyncQueueItemModel>> listUnuploadedItems(String userId) async {
    final rows = await _database.rawQuery(
      '''
      SELECT
        sq.id,
        sq.entityType,
        sq.entityId,
        sq.status,
        sq.attempts,
        sq.lastError,
        sq.nextAttemptAt,
        sq.createdAt,
        sq.updatedAt,
        CASE
          WHEN sq.entityType = 'sale' THEN sl.total
          WHEN sq.entityType = 'expense' THEN el.amount
          WHEN sq.entityType = 'fx_exchange' THEN fx.toAmount
          ELSE NULL
        END AS amount,
        CASE
          WHEN sq.entityType = 'sale' THEN
            CASE WHEN sl.eventType = 'refund' THEN 'refund' ELSE COALESCE(sl.orderNo, '') END
          WHEN sq.entityType = 'expense' THEN COALESCE(el.type, el.category, '')
          WHEN sq.entityType = 'fx_exchange' THEN 'fx'
          ELSE sq.entityType
        END AS detail
      FROM SyncQueue sq
      LEFT JOIN SalesLedger sl ON sq.entityType = 'sale' AND sq.entityId = sl.id
      LEFT JOIN ExpenseLedger el ON sq.entityType = 'expense' AND sq.entityId = el.id
      LEFT JOIN FxExchangeLedger fx ON sq.entityType = 'fx_exchange' AND sq.entityId = fx.id
      WHERE sq.userId = ? AND sq.status IN ('pending', 'failed')
      ORDER BY sq.createdAt ASC
      ''',
      [userId],
    );

    return rows.map(SyncQueueItemModel.fromDatabaseEnriched).toList(growable: false);
  }

  @override
  Future<void> retryFailedItems(String userId) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final failed = await _database.query(
      'SyncQueue',
      columns: ['entityType', 'entityId'],
      where: "userId = ? AND status = 'failed'",
      whereArgs: [userId],
    );

    await _database.transaction((transaction) async {
      await transaction.update(
        'SyncQueue',
        {
          'status': 'pending',
          'nextAttemptAt': now,
          'updatedAt': now,
        },
        where: "userId = ? AND status = 'failed'",
        whereArgs: [userId],
      );

      for (final row in failed) {
        final entityType = row['entityType'] as String;
        final entityId = row['entityId'] as String;
        if (entityType == 'sale') {
          await transaction.update(
            'SalesLedger',
            {'syncStatus': 'pending'},
            where: 'id = ?',
            whereArgs: [entityId],
          );
        } else if (entityType == 'expense') {
          await transaction.update(
            'ExpenseLedger',
            {'syncStatus': 'pending'},
            where: 'id = ?',
            whereArgs: [entityId],
          );
        }
      }
    });
  }

  @override
  Future<void> markAttempt(DateTime attemptedAt) {
    return _saveMetadata(_lastAttemptKey, attemptedAt);
  }

  @override
  Future<void> markCompleted(DateTime completedAt) {
    return _saveMetadata(_lastCompletedKey, completedAt);
  }

  Future<void> _saveMetadata(String key, DateTime value) async {
    final isoValue = value.toUtc().toIso8601String();
    await _database.insert(
      'AppMetadata',
      {
        'key': key,
        'value': isoValue,
        'updatedAt': isoValue,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  DateTime? _parseDate(String? value) {
    return value == null ? null : DateTime.tryParse(value);
  }
}
