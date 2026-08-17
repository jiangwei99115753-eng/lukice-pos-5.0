import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/expense_entity.dart';
import '../../../domain/entities/settlement_entity.dart';
import '../../models/settlement_batch_model.dart';
import '../interfaces/settlement_datasource.dart';

class SettlementLocalDatasourceImpl implements SettlementLocalDatasource {
  final Database _database;

  SettlementLocalDatasourceImpl(this._database);

  @override
  Future<List<OpenSettlementItemEntity>> listOpen({
    required String userId,
    String? fromDate,
    String? toDate,
    String? supplierName,
  }) async {
    await _ensureAutomaticClassifications(userId);
    final where = StringBuffer(
      "sale.userId = ? AND sale.eventType = 'sale' AND item.requiresSettlement = 1",
    );
    final whereArgs = <Object>[userId];

    if (fromDate != null && fromDate.isNotEmpty) {
      where.write(' AND substr(sale.createdAt, 1, 10) >= ?');
      whereArgs.add(fromDate);
    }
    if (toDate != null && toDate.isNotEmpty) {
      where.write(' AND substr(sale.createdAt, 1, 10) <= ?');
      whereArgs.add(toDate);
    }
    if (supplierName != null && supplierName.isNotEmpty) {
      where.write(" AND lower(COALESCE(item.supplierName, '')) LIKE ?");
      whereArgs.add('%${supplierName.toLowerCase()}%');
    }

    final rows = await _database.rawQuery(
      '''
      SELECT
        item.id            AS saleItemId,
        sale.id            AS saleId,
        sale.orderNo       AS orderNo,
        sale.note          AS saleNote,
        sale.createdAt     AS soldAt,
        item.productId     AS productId,
        item.service       AS productName,
        item.quantity      AS qty,
        COALESCE(item.supplierName, '')  AS supplierName,
        COALESCE(item.supplierCost, 0)   AS defaultCost,
        COALESCE((
          SELECT SUM(line.settleQty) FROM SettlementLine line WHERE line.saleItemId = item.id
        ), 0) AS settledQty
      FROM SalesLedgerItem item
      JOIN SalesLedger sale ON sale.id = item.ledgerId
      WHERE $where
        AND NOT EXISTS (
          SELECT 1 FROM SalesLedger refund
          WHERE refund.originalSaleId = sale.id AND refund.eventType = 'refund'
        )
      ORDER BY sale.createdAt
      ''',
      whereArgs,
    );

    return rows
        .map((row) {
          final qty = (row['qty'] as num).toDouble();
          final settled = (row['settledQty'] as num).toDouble();
          final remain = qty - settled;
          final unit = (row['defaultCost'] as num).toDouble();
          final saleItemId = row['saleItemId'] as String;
          return OpenSettlementItemEntity(
            // Locally the sale item is the obligation; the server matches on it.
            id: saleItemId,
            saleId: row['saleId'] as String,
            saleItemId: saleItemId,
            orderNo: row['orderNo'] as String? ?? '',
            saleNote: row['saleNote'] as String?,
            productId: row['productId'] as String? ?? '',
            productName: row['productName'] as String? ?? '',
            qty: qty,
            settledQty: settled,
            remainQty: remain,
            soldAt: row['soldAt'] as String? ?? '',
            supplierName: row['supplierName'] as String? ?? '',
            defaultCost: unit,
            remainAmount: remain * unit,
            status: settled <= 0 ? 'open' : 'partial',
            userId: userId,
          );
        })
        .where((item) => item.remainQty > 0.000001)
        .toList(growable: false);
  }

  /// Ensures the initial broad rule is applied even when the user opens
  /// Settlement before visiting the POS/menu screen.
  Future<void> _ensureAutomaticClassifications(String userId) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.transaction((transaction) async {
      await transaction.rawInsert(
        '''
        INSERT OR IGNORE INTO LocalProductSettlement (
          userId, productId, requiresSettlement, supplierName,
          supplierCost, source, updatedAt
        )
        SELECT
          ?,
          product.id,
          CASE
            WHEN lower(
              COALESCE(menuGroup.name, '') || ' ' ||
              COALESCE(category.name, '') || ' ' ||
              COALESCE(product.name, '')
            ) LIKE '%beverage%'
              OR lower(
                COALESCE(menuGroup.name, '') || ' ' ||
                COALESCE(category.name, '') || ' ' ||
                COALESCE(product.name, '')
              ) LIKE '%drink%'
              OR lower(
                COALESCE(menuGroup.name, '') || ' ' ||
                COALESCE(category.name, '') || ' ' ||
                COALESCE(product.name, '')
              ) LIKE '%accommodation%'
              OR lower(
                COALESCE(menuGroup.name, '') || ' ' ||
                COALESCE(category.name, '') || ' ' ||
                COALESCE(product.name, '')
              ) LIKE '%hotel%'
              OR lower(product.name) LIKE '%room%'
              OR lower(product.name) LIKE '%repair%'
              OR product.name LIKE '%维修%'
              OR product.name LIKE '%修理%'
              OR product.name LIKE '%ສ້ອມ%'
            THEN 0
            ELSE 1
          END,
          COALESCE(product.supplierName, ''),
          COALESCE(product.supplierCost, 0),
          'auto',
          ?
        FROM Product product
        LEFT JOIN MenuCategory category ON category.id = product.categoryId
        LEFT JOIN MenuGroup menuGroup ON menuGroup.id = category.groupId
        ''',
        [userId, now],
      );
      await transaction.rawUpdate(
        '''
        UPDATE SalesLedgerItem
        SET requiresSettlement = COALESCE((
          SELECT local.requiresSettlement
          FROM LocalProductSettlement local
          WHERE local.userId = ?
            AND local.productId = SalesLedgerItem.productId
        ), requiresSettlement)
        WHERE ledgerId IN (
          SELECT id FROM SalesLedger WHERE userId = ?
        )
        ''',
        [userId, userId],
      );
    });
  }

  @override
  Future<void> createBatch(SettlementBatchModel batch) async {
    await _database.transaction((transaction) async {
      final now = DateTime.now().toUtc().toIso8601String();

      await transaction.insert('SettlementBatch', {
        'id': batch.id,
        'userId': batch.userId,
        'deviceId': batch.deviceId,
        'supplierName': batch.supplierName,
        'settleDate': batch.settleDate,
        'paymentMethod': batch.paymentMethod,
        'totalAmount': batch.totalAmount,
        'expenseId': batch.expenseId,
        'note': batch.note,
        'createdAt': batch.createdAt.toUtc().toIso8601String(),
        'syncStatus': ExpenseSyncStatus.pending.name,
        'uploadedAt': null,
      });

      for (final line in batch.lines) {
        await transaction.insert('SettlementLine', {
          'id': '${batch.id}_${line.saleItemId}',
          'batchId': batch.id,
          'saleId': line.saleId,
          'saleItemId': line.saleItemId,
          'productId': line.productId,
          'productName': line.productName,
          'settleQty': line.settleQty,
          'settleUnitPrice': line.settleUnitPrice,
          'settleAmount': line.settleAmount,
          'supplierName': line.supplierName,
        });
      }

      // The supplier payout is an expense. The server derives its own row from
      // the batch, so this one is never queued through uploadExpense.
      await transaction.insert('ExpenseLedger', {
        'id': batch.expenseId,
        'deviceId': batch.deviceId,
        'userId': batch.userId,
        // Full ISO timestamp: the expense list filters `date` against
        // DateTime.toIso8601String() bounds, a bare yyyy-MM-dd sorts before them.
        'date': DateTime.parse(batch.settleDate).toIso8601String(),
        'type': 'supplier_settlement',
        'category':
            batch.supplierName.isEmpty ? 'Settlement' : batch.supplierName,
        'amount': batch.totalAmount,
        'paymentMethod': batch.paymentMethod.toLowerCase(),
        'note': batch.note,
        'createdAt': batch.createdAt.toUtc().toIso8601String(),
        'syncStatus': ExpenseSyncStatus.pending.name,
        'uploadedAt': null,
      });

      await transaction.insert('SyncQueue', {
        'id': 'settlement:${batch.id}',
        'entityType': 'settlement',
        'entityId': batch.id,
        'userId': batch.userId,
        'payloadJson': jsonEncode(batch.toJson()),
        'status': ExpenseSyncStatus.pending.name,
        'attempts': 0,
        'createdAt': now,
        'updatedAt': now,
      });
    });
  }

  @override
  Future<List<SettlementBatchModel>> getPendingBatches({
    required String userId,
    int limit = 20,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await _database.query(
      'SyncQueue',
      where:
          "entityType = 'settlement' AND userId = ? AND status != 'synced' AND "
          '(nextAttemptAt IS NULL OR nextAttemptAt <= ?)',
      whereArgs: [userId, now],
      orderBy: 'createdAt',
      limit: limit,
    );

    return rows
        .map(
          (row) => SettlementBatchModel.fromJson(
            jsonDecode(row['payloadJson'] as String) as Map<String, dynamic>,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> markSynced({
    required String batchId,
    required DateTime uploadedAt,
  }) async {
    final stamp = uploadedAt.toUtc().toIso8601String();
    await _database.transaction((transaction) async {
      await transaction.update(
        'SettlementBatch',
        {
          'syncStatus': ExpenseSyncStatus.synced.name,
          'uploadedAt': stamp,
        },
        where: 'id = ?',
        whereArgs: [batchId],
      );
      final batchRows = await transaction.query(
        'SettlementBatch',
        columns: ['expenseId'],
        where: 'id = ?',
        whereArgs: [batchId],
        limit: 1,
      );
      final expenseId = batchRows.isEmpty
          ? ''
          : batchRows.first['expenseId'] as String? ?? '';
      if (expenseId.isNotEmpty) {
        await transaction.update(
          'ExpenseLedger',
          {
            'syncStatus': ExpenseSyncStatus.synced.name,
            'uploadedAt': stamp,
          },
          where: 'id = ?',
          whereArgs: [expenseId],
        );
      }
      await transaction.delete(
        'SyncQueue',
        where: "entityType = 'settlement' AND entityId = ?",
        whereArgs: [batchId],
      );
    });
  }

  @override
  Future<void> markFailed({
    required String batchId,
    required String error,
    DateTime? nextAttemptAt,
  }) async {
    final rows = await _database.query(
      'SyncQueue',
      columns: ['attempts'],
      where: "entityType = 'settlement' AND entityId = ?",
      whereArgs: [batchId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return;
    }

    final attempts = (rows.first['attempts'] as int) + 1;
    final delayMinutes = min(60, pow(2, min(attempts, 6)).toInt());
    final now = DateTime.now().toUtc();
    final scheduled =
        nextAttemptAt?.toUtc() ?? now.add(Duration(minutes: delayMinutes));
    await _database.update(
      'SyncQueue',
      {
        'status': ExpenseSyncStatus.failed.name,
        'attempts': attempts,
        'lastError': error,
        'nextAttemptAt': scheduled.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      },
      where: "entityType = 'settlement' AND entityId = ?",
      whereArgs: [batchId],
    );
    await _database.update(
      'SettlementBatch',
      {'syncStatus': ExpenseSyncStatus.failed.name},
      where: 'id = ?',
      whereArgs: [batchId],
    );
  }
}
