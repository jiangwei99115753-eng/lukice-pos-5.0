import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:lukice_pos/data/datasources/local/report_local_datasource_impl.dart';
import 'package:lukice_pos/data/repositories/report_repository_impl.dart';
import 'package:lukice_pos/domain/entities/local_report_entity.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('resolveReportRange uses local calendar boundaries', () {
    final now = DateTime(2026, 7, 30, 15, 20);
    final today = ReportRepositoryImpl.resolveReportRange(ReportPeriod.today, now: now);
    expect(today.start, DateTime(2026, 7, 30));
    expect(today.endExclusive, DateTime(2026, 7, 31));

    final week = ReportRepositoryImpl.resolveReportRange(ReportPeriod.thisWeek, now: now);
    expect(week.start, DateTime(2026, 7, 27));
    expect(week.endExclusive, DateTime(2026, 7, 31));

    final month = ReportRepositoryImpl.resolveReportRange(ReportPeriod.thisMonth, now: now);
    expect(month.start, DateTime(2026, 7, 1));
    expect(month.endExclusive, DateTime(2026, 7, 31));

    final custom = ReportRepositoryImpl.resolveReportRange(
      ReportPeriod.custom,
      rangeStart: DateTime(2026, 7, 1),
      rangeEndExclusive: DateTime(2026, 7, 16),
    );
    expect(custom.start, DateTime(2026, 7, 1));
    expect(custom.endExclusive, DateTime(2026, 7, 16));
  });

  test('aggregates sales refunds and expenses for the selected user', () async {
    final database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(database.close);
    await _createTables(database);

    await database.insert('SalesLedger', {
      'id': 'sale-1',
      'eventType': 'sale',
      'userId': 'user-1',
      'paymentMethod': 'cash',
      'total': 100,
      'createdAt': '2026-07-30T02:00:00.000Z',
    });
    await database.insert('SalesLedger', {
      'id': 'sale-2',
      'eventType': 'sale',
      'userId': 'user-1',
      'paymentMethod': 'card',
      'total': 50,
      'createdAt': '2026-07-30T03:00:00.000Z',
    });
    await database.insert('SalesLedger', {
      'id': 'refund-1',
      'eventType': 'refund',
      'userId': 'user-1',
      'paymentMethod': 'cash',
      'total': 20,
      'createdAt': '2026-07-30T04:00:00.000Z',
    });
    await database.insert('SalesLedger', {
      'id': 'sale-other',
      'eventType': 'sale',
      'userId': 'user-2',
      'paymentMethod': 'cash',
      'total': 999,
      'createdAt': '2026-07-30T05:00:00.000Z',
    });
    await database.insert('ExpenseLedger', {
      'id': 'expense-1',
      'userId': 'user-1',
      'paymentMethod': 'cash',
      'amount': 30,
      'date': '2026-07-30T00:00:00.000',
    });

    final datasource = ReportLocalDatasourceImpl(database);
    final report = await datasource.getLocalReport(
      userId: 'user-1',
      period: ReportPeriod.today,
      rangeStart: DateTime(2026, 7, 30),
      rangeEndExclusive: DateTime(2026, 7, 31),
    );

    expect(report.saleCount, 2);
    expect(report.saleTotal, 150);
    expect(report.refundCount, 1);
    expect(report.refundTotal, 20);
    expect(report.netSales, 130);
    expect(report.expenseCount, 1);
    expect(report.expenseTotal, 30);
    expect(report.netCashflow, 100);
    expect(report.salePayments, hasLength(2));
  });
}

Future<void> _createTables(Database database) async {
  await database.execute('''
    CREATE TABLE SalesLedger (
      id TEXT PRIMARY KEY,
      eventType TEXT NOT NULL,
      userId TEXT NOT NULL,
      paymentMethod TEXT NOT NULL,
      total REAL NOT NULL,
      createdAt TEXT NOT NULL
    )
  ''');
  await database.execute('''
    CREATE TABLE ExpenseLedger (
      id TEXT PRIMARY KEY,
      userId TEXT NOT NULL,
      paymentMethod TEXT NOT NULL,
      amount REAL NOT NULL,
      date TEXT NOT NULL
    )
  ''');
}
