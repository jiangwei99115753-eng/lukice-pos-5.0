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
  });

  double get netSales => saleTotal - refundTotal;

  double get netCashflow => netSales - expenseTotal;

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
      ];
}
