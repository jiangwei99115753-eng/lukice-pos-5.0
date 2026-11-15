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

    final technicianReports = await _getTechnicianReports(
      userId: userId,
      salesStart: salesStart,
      salesEnd: salesEnd,
      expenseStart: expenseStart,
      expenseEnd: expenseEnd,
    );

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
      technicianReports: technicianReports,
    );
  }

  Future<List<TechnicianReportModel>> _getTechnicianReports({
    required String userId,
    required String salesStart,
    required String salesEnd,
    required String expenseStart,
    required String expenseEnd,
  }) async {
    try {
      final techNames = <String, String>{};
      try {
        final techRows = await _database.rawQuery(
          'SELECT techNo, name FROM Technicians WHERE userId = ?',
          [userId],
        );
        for (final row in techRows) {
          final no = (row['techNo'] as String?)?.trim();
          final name = (row['name'] as String?)?.trim();
          if (no != null && no.isNotEmpty && name != null && name.isNotEmpty) {
            techNames[no] = name;
          }
        }
      } catch (_) {
        // Technicians table may not exist in mock unit test databases
      }

      final techMap = <String, _TechAccumulator>{};

      try {
        final itemRows = await _database.rawQuery(
          '''
          SELECT sli.techNo, sli.techName, sl.eventType, sli.serviceType,
                 COUNT(*) AS itemCount,
                 COALESCE(SUM(sli.total), 0) AS totalAmount,
                 COALESCE(SUM(sli.commissionAmount), 0) AS totalCommission
          FROM SalesLedgerItem sli
          JOIN SalesLedger sl ON sli.ledgerId = sl.id
          WHERE sl.userId = ? AND sl.createdAt >= ? AND sl.createdAt < ?
            AND sli.techNo IS NOT NULL AND sli.techNo != ''
          GROUP BY sli.techNo, sli.techName, sl.eventType, sli.serviceType
          ''',
          [userId, salesStart, salesEnd],
        );

        for (final row in itemRows) {
          final techNo = (row['techNo'] as String?)?.trim() ?? '';
          if (techNo.isEmpty) continue;
          final rowName = (row['techName'] as String?)?.trim();
          final techName = (rowName != null && rowName.isNotEmpty)
              ? rowName
              : (techNames[techNo] ?? '#$techNo');

          final acc = techMap.putIfAbsent(
            techNo,
            () => _TechAccumulator(techNo: techNo, techName: techName),
          );
          if (acc.techName.startsWith('#') && techName != acc.techName) {
            acc.techName = techName;
          }

          final eventType = row['eventType'] as String? ?? 'sale';
          final serviceType = row['serviceType'] as String? ?? 'turn';
          final count = (row['itemCount'] as num?)?.toInt() ?? 0;
          final amount = (row['totalAmount'] as num?)?.toDouble() ?? 0.0;
          final comm = (row['totalCommission'] as num?)?.toDouble() ?? 0.0;

          if (eventType == 'refund') {
            acc.refundCount += count;
            acc.refundCommission += comm.abs();
          } else {
            if (serviceType == 'request') {
              acc.requestCount += count;
            } else {
              acc.turnCount += count;
            }
            acc.totalServiceAmount += amount;
            acc.totalCommission += comm;
          }
        }
      } catch (_) {
        // SalesLedgerItem table may not exist in mock unit test databases
      }

      try {
        final advanceRows = await _database.rawQuery(
          '''
          SELECT type, category, amount, note
          FROM ExpenseLedger
          WHERE userId = ? AND date >= ? AND date < ?
            AND (category = 'Tech Advance' OR note LIKE '%[tech:%')
          ''',
          [userId, expenseStart, expenseEnd],
        );

        for (final row in advanceRows) {
          final note = row['note'] as String?;
          final type = row['type'] as String?;
          final amount = (row['amount'] as num?)?.toDouble() ?? 0.0;

          String? matchedTechNo;
          if (note != null) {
            final m = RegExp(r'\[tech:([^\]]+)\]').firstMatch(note);
            if (m != null) matchedTechNo = m.group(1)?.trim();
          }
          if (matchedTechNo == null && type != null) {
            final m = RegExp(r'(\d+)').firstMatch(type);
            if (m != null) matchedTechNo = m.group(1)?.trim();
          }

          if (matchedTechNo != null && matchedTechNo.isNotEmpty) {
            final techName = techNames[matchedTechNo] ?? '#$matchedTechNo';
            final acc = techMap.putIfAbsent(
              matchedTechNo,
              () => _TechAccumulator(techNo: matchedTechNo!, techName: techName),
            );
            acc.advanceAmount += amount;
          }
        }
      } catch (_) {
        // Fallback if query fails
      }

      final reports = techMap.values.map((acc) {
        return TechnicianReportModel(
          techNo: acc.techNo,
          techName: acc.techName,
          turnCount: acc.turnCount,
          requestCount: acc.requestCount,
          refundCount: acc.refundCount,
          totalServiceAmount: acc.totalServiceAmount,
          totalCommission: acc.totalCommission,
          refundCommission: acc.refundCommission,
          advanceAmount: acc.advanceAmount,
        );
      }).toList();

      reports.sort((a, b) {
        final intA = int.tryParse(a.techNo);
        final intB = int.tryParse(b.techNo);
        if (intA != null && intB != null) {
          return intA.compareTo(intB);
        }
        return a.techNo.compareTo(b.techNo);
      });

      return reports;
    } catch (_) {
      return const [];
    }
  }
}

class _TechAccumulator {
  final String techNo;
  String techName;
  int turnCount = 0;
  int requestCount = 0;
  int refundCount = 0;
  double totalServiceAmount = 0.0;
  double totalCommission = 0.0;
  double refundCommission = 0.0;
  double advanceAmount = 0.0;

  _TechAccumulator({required this.techNo, required this.techName});
}
