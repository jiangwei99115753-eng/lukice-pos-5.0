import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:lukice_pos/data/datasources/local/expense_local_datasource_impl.dart';
import 'package:lukice_pos/data/models/expense_model.dart';
import 'package:lukice_pos/domain/entities/expense_entity.dart';
import 'package:lukice_pos/domain/entities/sale_entity.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('stores expense and removes queue item after synchronization', () async {
    final database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(database.close);
    await _createTables(database);
    final datasource = ExpenseLocalDatasourceImpl(database);
    final expense = ExpenseModel(
      id: 'expense-id',
      deviceId: 'device-id',
      userId: 'user-id',
      date: DateTime(2026, 7, 30),
      type: 'Printer Paper',
      category: '采购',
      amount: 50000,
      paymentMethod: PaymentMethod.cash,
      createdAt: DateTime.utc(2026, 7, 30),
      syncStatus: ExpenseSyncStatus.pending,
    );

    await datasource.createExpense(expense);

    expect((await datasource.getExpenses(userId: 'user-id')).single.id, expense.id);
    expect((await datasource.getPendingExpenses(userId: 'user-id')).single.id, expense.id);

    await datasource.markSynced(expenseId: expense.id, uploadedAt: DateTime.utc(2026, 7, 30, 1));

    expect((await datasource.getExpenses(userId: 'user-id')).single.syncStatus, ExpenseSyncStatus.synced);
    expect(await datasource.getPendingExpenses(userId: 'user-id'), isEmpty);
  });
}

Future<void> _createTables(Database database) async {
  await database.execute('''
    CREATE TABLE ExpenseLedger (
      id TEXT PRIMARY KEY,
      deviceId TEXT NOT NULL,
      userId TEXT NOT NULL,
      date TEXT NOT NULL,
      type TEXT NOT NULL,
      category TEXT,
      amount REAL NOT NULL,
      paymentMethod TEXT NOT NULL,
      note TEXT,
      createdAt TEXT NOT NULL,
      syncStatus TEXT NOT NULL,
      uploadedAt TEXT
    )
  ''');
  await database.execute('''
    CREATE TABLE SyncQueue (
      id TEXT PRIMARY KEY,
      entityType TEXT NOT NULL,
      entityId TEXT NOT NULL,
      userId TEXT NOT NULL,
      payloadJson TEXT NOT NULL,
      status TEXT NOT NULL,
      attempts INTEGER NOT NULL,
      lastError TEXT,
      nextAttemptAt TEXT,
      createdAt TEXT NOT NULL,
      updatedAt TEXT NOT NULL,
      UNIQUE (entityType, entityId)
    )
  ''');
}
