import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/sale_entity.dart';
import '../../models/sale_item_model.dart';
import '../../models/sale_model.dart';
import '../interfaces/sales_datasource.dart';

class SalesLocalDatasourceImpl implements SalesLocalDatasource {
  final Database _database;

  SalesLocalDatasourceImpl(this._database);

  @override
  Future<SaleModel> createSale(SaleModel sale) async {
    return _database.transaction((transaction) => _insertLedger(transaction, sale));
  }

  @override
  Future<SaleModel> createRefund(SaleModel refund) async {
    return _database.transaction((transaction) async {
      final originalRows = await transaction.query(
        'SalesLedger',
        columns: ['id'],
        where: "id = ? AND userId = ? AND eventType = 'sale'",
        whereArgs: [refund.originalSaleId, refund.userId],
        limit: 1,
      );
      if (originalRows.isEmpty) {
        throw StateError('Original sale not found.');
      }

      final existingRefunds = await transaction.query(
        'SalesLedger',
        columns: ['id'],
        where: "originalSaleId = ? AND eventType = 'refund'",
        whereArgs: [refund.originalSaleId],
        limit: 1,
      );
      if (existingRefunds.isNotEmpty) {
        throw StateError('This order was already refunded.');
      }

      return _insertLedger(transaction, refund);
    });
  }

  @override
  Future<SaleModel?> getSale({
    required String id,
    required String userId,
  }) async {
    final rows = await _database.query(
      'SalesLedger',
      where: 'id = ? AND userId = ?',
      whereArgs: [id, userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }

    final items = await _database.query('SalesLedgerItem', where: 'ledgerId = ?', whereArgs: [id]);
    return _fromDatabase(rows.first, items);
  }

  @override
  Future<List<SaleModel>> getTransactions({
    required String userId,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    int limit = 50,
    int offset = 0,
  }) async {
    final where = StringBuffer('userId = ?');
    final whereArgs = <Object>[userId];

    if (rangeStart != null) {
      where.write(' AND createdAt >= ?');
      whereArgs.add(rangeStart.toUtc().toIso8601String());
    }

    if (rangeEndExclusive != null) {
      where.write(' AND createdAt < ?');
      whereArgs.add(rangeEndExclusive.toUtc().toIso8601String());
    }

    final ledgerRows = await _database.query(
      'SalesLedger',
      where: where.toString(),
      whereArgs: whereArgs,
      orderBy: 'createdAt DESC',
      limit: limit,
      offset: offset,
    );
    if (ledgerRows.isEmpty) {
      return const [];
    }

    final ids = ledgerRows.map((row) => row['id'] as String).toList(growable: false);
    final itemRows = await _database.query(
      'SalesLedgerItem',
      where: 'ledgerId IN (${List.filled(ids.length, '?').join(',')})',
      whereArgs: ids,
    );
    final itemsByLedgerId = <String, List<Map<String, Object?>>>{};
    for (final itemRow in itemRows) {
      itemsByLedgerId.putIfAbsent(itemRow['ledgerId'] as String, () => []).add(itemRow);
    }

    return ledgerRows
        .map(
          (row) => _fromDatabase(
            row,
            itemsByLedgerId[row['id'] as String] ?? const [],
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Set<String>> findRefundedOriginalSaleIds({
    required String userId,
    required List<String> saleIds,
  }) async {
    if (saleIds.isEmpty) {
      return const {};
    }

    final rows = await _database.query(
      'SalesLedger',
      columns: ['originalSaleId'],
      where:
          "userId = ? AND eventType = 'refund' AND originalSaleId IN (${List.filled(saleIds.length, '?').join(',')})",
      whereArgs: [userId, ...saleIds],
    );

    return rows.map((row) => row['originalSaleId'] as String).toSet();
  }

  Future<SaleModel> _insertLedger(Transaction transaction, SaleModel sale) async {
    final businessDate = _businessDate(sale.createdAt.toLocal());
    final sequenceKey = sale.eventType == LedgerEventType.refund ? 'refund:$businessDate' : businessDate;
    final sequenceRows = await transaction.query(
      'DailyOrderSequence',
      where: 'businessDate = ?',
      whereArgs: [sequenceKey],
      limit: 1,
    );
    final nextNumber = sequenceRows.isEmpty ? 1 : (sequenceRows.first['lastNumber'] as int) + 1;
    await transaction.insert(
      'DailyOrderSequence',
      {
        'businessDate': sequenceKey,
        'lastNumber': nextNumber,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    final orderPrefix = sale.eventType == LedgerEventType.refund ? 'R-$businessDate' : businessDate;
    final persistedSale = sale.copyWith(orderNo: '$orderPrefix-${nextNumber.toString().padLeft(4, '0')}');
    await transaction.insert('SalesLedger', _saleRow(persistedSale));
    for (final item in persistedSale.items) {
      await transaction.insert('SalesLedgerItem', {
        'id': item.id,
        'ledgerId': persistedSale.id,
        'productId': item.productId,
        'service': item.service,
        'quantity': item.quantity,
        'price': item.price,
        'total': item.total,
        'note': item.note,
        'requiresSettlement': item.requiresSettlement ? 1 : 0,
        'supplierName': item.supplierName,
        'supplierCost': item.supplierCost,
        'techNo': item.techNo,
        'techName': item.techName,
        'commissionAmount': item.commissionAmount,
        'serviceType': item.serviceType,
      });
    }

    final now = DateTime.now().toUtc().toIso8601String();
    await transaction.insert('SyncQueue', {
      'id': 'sale:${persistedSale.id}',
      'entityType': 'sale',
      'entityId': persistedSale.id,
      'userId': persistedSale.userId,
      'payloadJson': jsonEncode(persistedSale.toJson()),
      'status': SaleSyncStatus.pending.name,
      'attempts': 0,
      'createdAt': now,
      'updatedAt': now,
    });

    return persistedSale;
  }

  @override
  Future<List<SaleModel>> getPendingSales({
    required String userId,
    int limit = 20,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await _database.query(
      'SyncQueue',
      where:
          "entityType = 'sale' AND userId = ? AND status != 'synced' AND (nextAttemptAt IS NULL OR nextAttemptAt <= ?)",
      whereArgs: [userId, now],
      orderBy: 'createdAt',
      limit: limit,
    );

    return rows
        .map((row) => SaleModel.fromJson(jsonDecode(row['payloadJson'] as String) as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<void> markSynced({
    required String saleId,
    required DateTime uploadedAt,
  }) async {
    await _database.transaction((transaction) async {
      await transaction.update(
        'SalesLedger',
        {
          'syncStatus': SaleSyncStatus.synced.name,
          'uploadedAt': uploadedAt.toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [saleId],
      );
      await transaction.delete(
        'SyncQueue',
        where: "entityType = 'sale' AND entityId = ?",
        whereArgs: [saleId],
      );
    });
  }

  @override
  Future<void> markFailed({
    required String saleId,
    required String error,
    DateTime? nextAttemptAt,
  }) async {
    final rows = await _database.query(
      'SyncQueue',
      columns: ['attempts'],
      where: "entityType = 'sale' AND entityId = ?",
      whereArgs: [saleId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return;
    }

    final attempts = (rows.first['attempts'] as int) + 1;
    final delayMinutes = min(60, pow(2, min(attempts, 6)).toInt());
    final now = DateTime.now().toUtc();
    final scheduled = nextAttemptAt?.toUtc() ?? now.add(Duration(minutes: delayMinutes));
    await _database.update(
      'SyncQueue',
      {
        'status': SaleSyncStatus.failed.name,
        'attempts': attempts,
        'lastError': error,
        'nextAttemptAt': scheduled.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      },
      where: "entityType = 'sale' AND entityId = ?",
      whereArgs: [saleId],
    );
    await _database.update(
      'SalesLedger',
      {'syncStatus': SaleSyncStatus.failed.name},
      where: 'id = ?',
      whereArgs: [saleId],
    );
  }

  SaleModel _fromDatabase(
    Map<String, Object?> row,
    List<Map<String, Object?>> itemRows,
  ) {
    return SaleModel(
      id: row['id'] as String,
      eventType: LedgerEventType.values.byName(row['eventType'] as String),
      originalSaleId: row['originalSaleId'] as String?,
      orderNo: row['orderNo'] as String,
      deviceId: row['deviceId'] as String,
      userId: row['userId'] as String,
      vipUserId: row['vipUserId'] as String?,
      vipNumber: row['vipNumber'] as String?,
      items: itemRows
          .map(
            (item) => SaleItemModel(
              id: item['id'] as String,
              productId: item['productId'] as String?,
              service: item['service'] as String,
              quantity: (item['quantity'] as num).toDouble(),
              price: (item['price'] as num).toDouble(),
              total: (item['total'] as num).toDouble(),
              note: item['note'] as String?,
              requiresSettlement: (item['requiresSettlement'] as num?)?.toInt() == 1,
              supplierName: item['supplierName'] as String?,
              supplierCost: (item['supplierCost'] as num?)?.toDouble(),
              techNo: item['techNo'] as String?,
              techName: item['techName'] as String?,
              commissionAmount: (item['commissionAmount'] as num?)?.toDouble(),
              serviceType: item['serviceType'] as String?,
            ),
          )
          .toList(growable: false),
      subtotal: (row['subtotal'] as num).toDouble(),
      discountType: DiscountType.values.byName(row['discountType'] as String),
      discountValue: (row['discountValue'] as num).toDouble(),
      discountAmount: (row['discountAmount'] as num).toDouble(),
      total: (row['total'] as num).toDouble(),
      paymentMethod: PaymentMethod.values.byName(row['paymentMethod'] as String),
      receivedAmount: (row['receivedAmount'] as num).toDouble(),
      changeAmount: (row['changeAmount'] as num).toDouble(),
      note: row['note'] as String?,
      reason: row['reason'] as String?,
      createdAt: DateTime.parse(row['createdAt'] as String).toUtc(),
      syncStatus: SaleSyncStatus.values.byName(row['syncStatus'] as String),
      uploadedAt: row['uploadedAt'] == null ? null : DateTime.parse(row['uploadedAt'] as String).toUtc(),
    );
  }

  Map<String, Object?> _saleRow(SaleModel sale) {
    return {
      'id': sale.id,
      'eventType': sale.eventType.name,
      'originalSaleId': sale.originalSaleId,
      'orderNo': sale.orderNo,
      'deviceId': sale.deviceId,
      'userId': sale.userId,
      'vipUserId': sale.vipUserId,
      'vipNumber': sale.vipNumber,
      'subtotal': sale.subtotal,
      'discountType': sale.discountType.name,
      'discountValue': sale.discountValue,
      'discountAmount': sale.discountAmount,
      'total': sale.total,
      'paymentMethod': sale.paymentMethod.name,
      'receivedAmount': sale.receivedAmount,
      'changeAmount': sale.changeAmount,
      'note': sale.note,
      'reason': sale.reason,
      'createdAt': sale.createdAt.toUtc().toIso8601String(),
      'syncStatus': sale.syncStatus.name,
      'uploadedAt': sale.uploadedAt?.toUtc().toIso8601String(),
    };
  }

  String _businessDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}'
        '${date.month.toString().padLeft(2, '0')}'
        '${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Future<Map<String, double>> productSoldQuantities(String userId) async {
    final rows = await _database.rawQuery(
      '''
      SELECT i.productId AS productId,
             SUM(
               CASE
                 WHEN l.eventType = 'sale' THEN i.quantity
                 WHEN l.eventType = 'refund' THEN -i.quantity
                 ELSE 0
               END
             ) AS qty
      FROM SalesLedgerItem i
      INNER JOIN SalesLedger l ON l.id = i.ledgerId
      WHERE l.userId = ?
        AND i.productId IS NOT NULL
        AND i.productId != ''
      GROUP BY i.productId
      ''',
      [userId],
    );
    final result = <String, double>{};
    for (final row in rows) {
      final id = row['productId'] as String?;
      if (id == null || id.isEmpty) {
        continue;
      }
      final qty = (row['qty'] as num?)?.toDouble() ?? 0;
      if (qty > 0) {
        result[id] = qty;
      }
    }
    return result;
  }

  @override
  Future<void> clearLocalSalesData(String userId) async {
    await _database.transaction((txn) async {
      await txn.execute(
        '''
        DELETE FROM SalesLedgerItem
        WHERE ledgerId IN (SELECT id FROM SalesLedger WHERE userId = ?)
        ''',
        [userId],
      );
      await txn.delete('SalesLedger', where: 'userId = ?', whereArgs: [userId]);

      await txn.execute(
        '''
        DELETE FROM OpenOrderItem
        WHERE orderId IN (SELECT id FROM OpenOrder WHERE userId = ?)
        ''',
        [userId],
      );
      await txn.delete('OpenOrder', where: 'userId = ?', whereArgs: [userId]);

      await txn.execute(
        '''
        DELETE FROM SettlementLine
        WHERE batchId IN (SELECT id FROM SettlementBatch WHERE userId = ?)
        ''',
        [userId],
      );
      await txn.delete('SettlementBatch', where: 'userId = ?', whereArgs: [userId]);

      await txn.delete('ExpenseLedger', where: 'userId = ?', whereArgs: [userId]);

      await txn.delete('FxExchangeLedger', where: 'userId = ?', whereArgs: [userId]);

      await txn.delete('SyncQueue', where: 'userId = ?', whereArgs: [userId]);
      // Sequence table is device-global (no userId column).
      await txn.delete('DailyOrderSequence');
      await txn.delete('UserMenuStats', where: 'userId = ?', whereArgs: [userId]);
    });
  }
}
