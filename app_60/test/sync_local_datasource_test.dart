import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:lukice_pos/data/datasources/local/sync_local_datasource_impl.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('summarizes the current user queue and stores sync timestamps', () async {
    final database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(database.close);
    await _createTables(database);
    final datasource = SyncLocalDatasourceImpl(database);
    final attemptedAt = DateTime.utc(2026, 7, 30, 1);
    final completedAt = DateTime.utc(2026, 7, 30, 1, 5);

    await _insertQueueItem(database, id: 'sale:1', entityType: 'sale', userId: 'user-1', status: 'pending');
    await _insertQueueItem(database, id: 'sale:2', entityType: 'sale', userId: 'user-1', status: 'failed');
    await _insertQueueItem(database, id: 'expense:1', entityType: 'expense', userId: 'user-1', status: 'pending');
    await _insertQueueItem(database, id: 'sale:other', entityType: 'sale', userId: 'user-2', status: 'pending');
    await datasource.markAttempt(attemptedAt);
    await datasource.markCompleted(completedAt);

    final status = await datasource.getStatus('user-1');

    expect(status.pendingSales, 2);
    expect(status.pendingExpenses, 1);
    expect(status.failedItems, 1);
    expect(status.lastAttemptAt, attemptedAt);
    expect(status.lastCompletedAt, completedAt);

    final failed = await datasource.listFailedItems('user-1');
    expect(failed, hasLength(1));
    expect(failed.single.entityId, 'sale:2');

    await datasource.retryFailedItems('user-1');
    final afterRetry = await datasource.getStatus('user-1');
    expect(afterRetry.failedItems, 0);
    expect(afterRetry.pendingSales, 2);
  });
}

Future<void> _createTables(Database database) async {
  await database.execute('''
    CREATE TABLE AppMetadata (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL,
      updatedAt TEXT NOT NULL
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
      updatedAt TEXT NOT NULL
    )
  ''');
  await database.execute('''
    CREATE TABLE SalesLedger (
      id TEXT PRIMARY KEY,
      syncStatus TEXT NOT NULL
    )
  ''');
  await database.execute('''
    CREATE TABLE ExpenseLedger (
      id TEXT PRIMARY KEY,
      syncStatus TEXT NOT NULL
    )
  ''');
}

Future<void> _insertQueueItem(
  Database database, {
  required String id,
  required String entityType,
  required String userId,
  required String status,
}) {
  const timestamp = '2026-07-30T00:00:00.000Z';

  return database.insert('SyncQueue', {
    'id': id,
    'entityType': entityType,
    'entityId': id,
    'userId': userId,
    'payloadJson': '{}',
    'status': status,
    'attempts': 0,
    'createdAt': timestamp,
    'updatedAt': timestamp,
  });
}
