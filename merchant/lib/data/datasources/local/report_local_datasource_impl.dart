import 'package:sqflite/sqflite.dart';

import '../../../domain/entities/local_report_entity.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../models/local_report_model.dart';
import '../interfaces/report_datasource.dart';

class ReportLocalDatasourceImpl implements ReportLocalDatasource {
  final Database _database;

  ReportLocalDatasourceImpl(this._database);

  @override
  Future<LocalReportModel> getLocalReport({
    required String userId,
    required ReportPeriod period,
    required DateTime rangeStart,
    required DateTime rangeEndExclusive,
  }) async {
    final salesStart = rangeStart.toUtc().toIso8601String();
    final salesEnd = rangeEndExclusive.toUtc().toIso8601String();
    final expenseStart = rangeStart.toIso8601String();
    final expenseEnd = rangeEndExclusive.toIso8601String();

    final salesRows = await _database.rawQuery(
      '''
      SELECT eventType, paymentMethod,
             COUNT(*) AS itemCount,
             COALESCE(SUM(total), 0) AS itemTotal
      FROM SalesLedger
      WHERE userId = ? AND createdAt >= ? AND createdAt < ?
      GROUP BY eventType, paymentMethod
      ''',
      [userId, salesStart, salesEnd],
    );

    final expenseRows = await _database.rawQuery(
      '''
      SELECT paymentMethod,
             COUNT(*) AS itemCount,
             COALESCE(SUM(amount), 0) AS itemTotal
      FROM ExpenseLedger
      WHERE userId = ? AND date >= ? AND date < ?
      GROUP BY paymentMethod
      ''',
      [userId, expenseStart, expenseEnd],
    );

    var saleCount = 0;
    var saleTotal = 0.0;
    var refundCount = 0;
    var refundTotal = 0.0;
    final salePaymentsMap = <PaymentMethod, ({int count, double total})>{};

    for (final row in salesRows) {
      final eventType = row['eventType'] as String? ?? LedgerEventType.sale.name;
      final method = LocalReportModel.paymentMethodFromName(row['paymentMethod'] as String?);
      final count = (row['itemCount'] as num?)?.toInt() ?? 0;
      final total = (row['itemTotal'] as num?)?.toDouble() ?? 0;

      if (eventType == LedgerEventType.refund.name) {
        refundCount += count;
        refundTotal += total;
      } else {
        saleCount += count;
        saleTotal += total;
        final existing = salePaymentsMap[method];
        salePaymentsMap[method] = (
          count: (existing?.count ?? 0) + count,
          total: (existing?.total ?? 0) + total,
        );
      }
    }

    var expenseCount = 0;
    var expenseTotal = 0.0;
    final expensePayments = <PaymentBreakdownModel>[];
    for (final row in expenseRows) {
      final method = LocalReportModel.paymentMethodFromName(row['paymentMethod'] as String?);
      final count = (row['itemCount'] as num?)?.toInt() ?? 0;
      final total = (row['itemTotal'] as num?)?.toDouble() ?? 0;
      expenseCount += count;
      expenseTotal += total;
      expensePayments.add(
        PaymentBreakdownModel(
          paymentMethod: method,
          count: count,
          total: total,
        ),
      );
    }

    final salePayments = PaymentMethod.values
        .where((method) => salePaymentsMap.containsKey(method))
        .map(
          (method) => PaymentBreakdownModel(
            paymentMethod: method,
            count: salePaymentsMap[method]!.count,
            total: salePaymentsMap[method]!.total,
          ),
        )
        .toList(growable: false);

    expensePayments.sort((left, right) => left.paymentMethod.index.compareTo(right.paymentMethod.index));

    return LocalReportModel(
      period: period,
      rangeStart: rangeStart,
      rangeEndExclusive: rangeEndExclusive,
      saleCount: saleCount,
      saleTotal: saleTotal,
      refundCount: refundCount,
      refundTotal: refundTotal,
      expenseCount: expenseCount,
      expenseTotal: expenseTotal,
      salePayments: salePayments,
      expensePayments: expensePayments,
    );
  }
}
