import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/fx_exchange_entity.dart';
import '../../models/fx_exchange_model.dart';

class FxExchangeLocalDatasource {
  final Database _database;

  FxExchangeLocalDatasource(this._database);

  Future<FxExchangeModel> create(FxExchangeModel exchange) async {
    await _database.transaction((txn) async {
      await txn.insert('FxExchangeLedger', exchange.toRow());
      final now = DateTime.now().toUtc().toIso8601String();
      await txn.insert('SyncQueue', {
        'id': 'fx_exchange:${exchange.id}',
        'entityType': 'fx_exchange',
        'entityId': exchange.id,
        'userId': exchange.userId,
        'payloadJson': jsonEncode(exchange.toJson()),
        'status': FxExchangeSyncStatus.pending.name,
        'attempts': 0,
        'createdAt': now,
        'updatedAt': now,
      });
    });
    return exchange;
  }

  Future<FxExchangeModel?> getById(String id) async {
    final rows = await _database.query(
      'FxExchangeLedger',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FxExchangeModel.fromRow(rows.first);
  }

  Future<FxExchangeModel?> findRefundFor(String originalExchangeId) async {
    final rows = await _database.query(
      'FxExchangeLedger',
      where: "eventType = 'refund' AND originalExchangeId = ?",
      whereArgs: [originalExchangeId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FxExchangeModel.fromRow(rows.first);
  }

  Future<List<FxExchangeModel>> listForUser({
    required String userId,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    int limit = 100,
  }) async {
    final where = StringBuffer('userId = ?');
    final args = <Object?>[userId];
    if (rangeStart != null) {
      where.write(' AND createdAt >= ?');
      args.add(rangeStart.toUtc().toIso8601String());
    }
    if (rangeEndExclusive != null) {
      where.write(' AND createdAt < ?');
      args.add(rangeEndExclusive.toUtc().toIso8601String());
    }
    final rows = await _database.query(
      'FxExchangeLedger',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'createdAt DESC',
      limit: limit,
    );
    return rows.map(FxExchangeModel.fromRow).toList(growable: false);
  }

  Future<Set<String>> refundedOriginalIds({required String userId}) async {
    final rows = await _database.query(
      'FxExchangeLedger',
      columns: ['originalExchangeId'],
      where: "userId = ? AND eventType = 'refund' AND originalExchangeId IS NOT NULL",
      whereArgs: [userId],
    );
    return {
      for (final row in rows)
        if ((row['originalExchangeId'] as String?)?.isNotEmpty ?? false)
          row['originalExchangeId'] as String,
    };
  }

  Future<List<FxExchangeModel>> listRecent({
    required String userId,
    int limit = 30,
  }) {
    return listForUser(userId: userId, limit: limit);
  }

  Future<List<FxExchangeModel>> getPending({
    required String userId,
    int limit = 20,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await _database.query(
      'SyncQueue',
      where:
          "entityType = 'fx_exchange' AND userId = ? AND status != 'synced' AND "
          '(nextAttemptAt IS NULL OR nextAttemptAt <= ?)',
      whereArgs: [userId, now],
      orderBy: 'createdAt ASC',
      limit: limit,
    );
    return rows
        .map(
          (row) => FxExchangeModel.fromJson(
            jsonDecode(row['payloadJson'] as String) as Map<String, dynamic>,
          ),
        )
        .toList(growable: false);
  }

  Future<void> markSynced({
    required String id,
    required DateTime uploadedAt,
  }) async {
    await _database.transaction((txn) async {
      await txn.update(
        'FxExchangeLedger',
        {
          'syncStatus': FxExchangeSyncStatus.synced.name,
          'uploadedAt': uploadedAt.toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        'SyncQueue',
        where: "entityType = 'fx_exchange' AND entityId = ?",
        whereArgs: [id],
      );
    });
  }

  Future<void> markFailed({
    required String id,
    required String error,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.transaction((txn) async {
      await txn.update(
        'FxExchangeLedger',
        {'syncStatus': FxExchangeSyncStatus.failed.name},
        where: 'id = ?',
        whereArgs: [id],
      );
      final rows = await txn.query(
        'SyncQueue',
        where: "entityType = 'fx_exchange' AND entityId = ?",
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final attempts = (rows.first['attempts'] as int? ?? 0) + 1;
      await txn.update(
        'SyncQueue',
        {
          'status': FxExchangeSyncStatus.failed.name,
          'attempts': attempts,
          'lastError': error,
          'updatedAt': now,
          'nextAttemptAt': DateTime.now()
              .toUtc()
              .add(Duration(minutes: attempts.clamp(1, 30)))
              .toIso8601String(),
        },
        where: "entityType = 'fx_exchange' AND entityId = ?",
        whereArgs: [id],
      );
    });
  }
}
