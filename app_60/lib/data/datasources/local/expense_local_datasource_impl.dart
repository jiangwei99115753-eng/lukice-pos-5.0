import 'dart:convert';
import 'dart:math';

import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/expense_entity.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../models/expense_model.dart';
import '../interfaces/expense_datasource.dart';

class ExpenseLocalDatasourceImpl implements ExpenseLocalDatasource {
  final Database _database;

  ExpenseLocalDatasourceImpl(this._database);

  @override
  Future<ExpenseModel> createExpense(ExpenseModel expense) async {
    await _database.transaction((transaction) async {
      await transaction.insert('ExpenseLedger', _databaseRow(expense));
      final now = DateTime.now().toUtc().toIso8601String();
      await transaction.insert('SyncQueue', {
        'id': 'expense:${expense.id}',
        'entityType': 'expense',
        'entityId': expense.id,
        'userId': expense.userId,
        'payloadJson': jsonEncode(expense.toJson()),
        'status': ExpenseSyncStatus.pending.name,
        'attempts': 0,
        'createdAt': now,
        'updatedAt': now,
      });
    });

    return expense;
  }

  @override
  Future<List<ExpenseModel>> getExpenses({
    required String userId,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    int limit = 50,
    int offset = 0,
  }) async {
    final where = StringBuffer('userId = ?');
    final whereArgs = <Object>[userId];

    if (rangeStart != null) {
      where.write(' AND date >= ?');
      whereArgs.add(rangeStart.toIso8601String());
    }

    if (rangeEndExclusive != null) {
      where.write(' AND date < ?');
      whereArgs.add(rangeEndExclusive.toIso8601String());
    }

    final rows = await _database.query(
      'ExpenseLedger',
      where: where.toString(),
      whereArgs: whereArgs,
      orderBy: 'date DESC, createdAt DESC',
      limit: limit,
      offset: offset,
    );

    return rows.map(_fromDatabase).toList(growable: false);
  }

  @override
  Future<({int count, double total})> getExpensesSummary({
    required String userId,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
  }) async {
    final where = StringBuffer('userId = ?');
    final whereArgs = <Object>[userId];

    if (rangeStart != null) {
      where.write(' AND date >= ?');
      whereArgs.add(rangeStart.toIso8601String());
    }

    if (rangeEndExclusive != null) {
      where.write(' AND date < ?');
      whereArgs.add(rangeEndExclusive.toIso8601String());
    }

    final rows = await _database.rawQuery(
      '''
      SELECT COUNT(*) AS itemCount, COALESCE(SUM(amount), 0) AS itemTotal
      FROM ExpenseLedger
      WHERE $where
      ''',
      whereArgs,
    );
    final row = rows.single;

    return (
      count: (row['itemCount'] as num?)?.toInt() ?? 0,
      total: (row['itemTotal'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  Future<List<ExpenseModel>> getPendingExpenses({
    required String userId,
    int limit = 20,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await _database.query(
      'SyncQueue',
      where: "entityType = 'expense' AND userId = ? AND status != 'synced' AND "
          '(nextAttemptAt IS NULL OR nextAttemptAt <= ?)',
      whereArgs: [userId, now],
      orderBy: 'createdAt',
      limit: limit,
    );

    return rows
        .map((row) => ExpenseModel.fromJson(jsonDecode(row['payloadJson'] as String) as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<void> markSynced({
    required String expenseId,
    required DateTime uploadedAt,
  }) async {
    await _database.transaction((transaction) async {
      await transaction.update(
        'ExpenseLedger',
        {
          'syncStatus': ExpenseSyncStatus.synced.name,
          'uploadedAt': uploadedAt.toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [expenseId],
      );
      await transaction.delete(
        'SyncQueue',
        where: "entityType = 'expense' AND entityId = ?",
        whereArgs: [expenseId],
      );
    });
  }

  @override
  Future<void> markFailed({
    required String expenseId,
    required String error,
    DateTime? nextAttemptAt,
  }) async {
    final rows = await _database.query(
      'SyncQueue',
      columns: ['attempts'],
      where: "entityType = 'expense' AND entityId = ?",
      whereArgs: [expenseId],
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
        'status': ExpenseSyncStatus.failed.name,
        'attempts': attempts,
        'lastError': error,
        'nextAttemptAt': scheduled.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      },
      where: "entityType = 'expense' AND entityId = ?",
      whereArgs: [expenseId],
    );
    await _database.update(
      'ExpenseLedger',
      {'syncStatus': ExpenseSyncStatus.failed.name},
      where: 'id = ?',
      whereArgs: [expenseId],
    );
  }

  ExpenseModel _fromDatabase(Map<String, Object?> row) {
    return ExpenseModel(
      id: row['id'] as String,
      deviceId: row['deviceId'] as String,
      userId: row['userId'] as String,
      date: DateTime.parse(row['date'] as String),
      type: row['type'] as String,
      category: row['category'] as String?,
      amount: (row['amount'] as num).toDouble(),
      paymentMethod: PaymentMethod.values.byName(row['paymentMethod'] as String),
      note: row['note'] as String?,
      createdAt: DateTime.parse(row['createdAt'] as String).toUtc(),
      syncStatus: ExpenseSyncStatus.values.byName(row['syncStatus'] as String),
      uploadedAt: row['uploadedAt'] == null ? null : DateTime.parse(row['uploadedAt'] as String).toUtc(),
    );
  }

  Map<String, Object?> _databaseRow(ExpenseModel expense) {
    return {
      'id': expense.id,
      'deviceId': expense.deviceId,
      'userId': expense.userId,
      'date': expense.date.toIso8601String(),
      'type': expense.type,
      'category': expense.category,
      'amount': expense.amount,
      'paymentMethod': expense.paymentMethod.name,
      'note': expense.note,
      'createdAt': expense.createdAt.toUtc().toIso8601String(),
      'syncStatus': expense.syncStatus.name,
      'uploadedAt': expense.uploadedAt?.toUtc().toIso8601String(),
    };
  }
}
