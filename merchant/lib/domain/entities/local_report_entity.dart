import 'package:equatable/equatable.dart';

import 'sale_entity.dart';

enum ReportPeriod {
  today,
  thisWeek,
  thisMonth,
  custom;

  String get label => switch (this) {
        ReportPeriod.today => 'Today',
        ReportPeriod.thisWeek => 'This week',
        ReportPeriod.thisMonth => 'This month',
        ReportPeriod.custom => 'Custom',
      };
}

class PaymentBreakdownEntity extends Equatable {
  final PaymentMethod paymentMethod;
  final int count;
  final double total;

  const PaymentBreakdownEntity({
    required this.paymentMethod,
    required this.count,
    required this.total,
  });

  @override
  List<Object?> get props => [paymentMethod, count, total];
}

class TechnicianReportEntity extends Equatable {
  final String techNo;
  final String techName;
  final int turnCount;
  final int requestCount;
  final int refundCount;
  final double totalServiceAmount;
  final double totalCommission;
  final double refundCommission;
  final double advanceAmount;

  const TechnicianReportEntity({
    required this.techNo,
    required this.techName,
    required this.turnCount,
    required this.requestCount,
    required this.refundCount,
    required this.totalServiceAmount,
    required this.totalCommission,
    required this.refundCommission,
    required this.advanceAmount,
  });

  int get totalOrders => turnCount + requestCount;
  double get netCommission => totalCommission - refundCommission;
  double get actualPay => netCommission - advanceAmount;

  @override
  List<Object?> get props => [
        techNo,
        techName,
        turnCount,
        requestCount,
        refundCount,
        totalServiceAmount,
        totalCommission,
        refundCommission,
        advanceAmount,
      ];
}

class LocalReportEntity extends Equatable {
  final ReportPeriod period;
  final DateTime rangeStart;
  final DateTime rangeEndExclusive;
  final int saleCount;
  final double saleTotal;
  final int refundCount;
  final double refundTotal;
  final int expenseCount;
  final double expenseTotal;
  final List<PaymentBreakdownEntity> salePayments;
  final List<PaymentBreakdownEntity> expensePayments;
  final List<TechnicianReportEntity> technicianReports;

  const LocalReportEntity({
    required this.period,
    required this.rangeStart,
    required this.rangeEndExclusive,
    required this.saleCount,
    required this.saleTotal,
    required this.refundCount,
    required this.refundTotal,
    required this.expenseCount,
    required this.expenseTotal,
    required this.salePayments,
    required this.expensePayments,
    this.technicianReports = const [],
  });

  double get netSales => saleTotal - refundTotal;

  double get netCashflow => netSales - expenseTotal;

  double get totalTechnicianCommission =>
      technicianReports.fold(0.0, (acc, item) => acc + item.netCommission);

  double get totalTechnicianAdvance =>
      technicianReports.fold(0.0, (acc, item) => acc + item.advanceAmount);

  double get totalTechnicianActualPay =>
      technicianReports.fold(0.0, (acc, item) => acc + item.actualPay);

  @override
  List<Object?> get props => [
        period,
        rangeStart,
        rangeEndExclusive,
        saleCount,
        saleTotal,
        refundCount,
        refundTotal,
        expenseCount,
        expenseTotal,
        salePayments,
        expensePayments,
        technicianReports,
      ];
}
