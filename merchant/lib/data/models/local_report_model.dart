import '../../domain/entities/local_report_entity.dart';
import '../../domain/entities/sale_entity.dart';

class PaymentBreakdownModel extends PaymentBreakdownEntity {
  const PaymentBreakdownModel({
    required super.paymentMethod,
    required super.count,
    required super.total,
  });

  PaymentBreakdownEntity toEntity() {
    return PaymentBreakdownEntity(
      paymentMethod: paymentMethod,
      count: count,
      total: total,
    );
  }
}

class TechnicianReportModel extends TechnicianReportEntity {
  const TechnicianReportModel({
    required super.techNo,
    required super.techName,
    required super.turnCount,
    required super.requestCount,
    required super.refundCount,
    required super.totalServiceAmount,
    required super.totalCommission,
    required super.refundCommission,
    required super.advanceAmount,
  });

  TechnicianReportEntity toEntity() {
    return TechnicianReportEntity(
      techNo: techNo,
      techName: techName,
      turnCount: turnCount,
      requestCount: requestCount,
      refundCount: refundCount,
      totalServiceAmount: totalServiceAmount,
      totalCommission: totalCommission,
      refundCommission: refundCommission,
      advanceAmount: advanceAmount,
    );
  }
}

class LocalReportModel extends LocalReportEntity {
  const LocalReportModel({
    required super.period,
    required super.rangeStart,
    required super.rangeEndExclusive,
    required super.saleCount,
    required super.saleTotal,
    required super.refundCount,
    required super.refundTotal,
    required super.expenseCount,
    required super.expenseTotal,
    required super.salePayments,
    required super.expensePayments,
    super.technicianReports = const [],
  });

  LocalReportEntity toEntity() {
    return LocalReportEntity(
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

  static PaymentMethod paymentMethodFromName(String? value) {
    return PaymentMethod.values.firstWhere(
      (method) => method.name == value,
      orElse: () => PaymentMethod.cash,
    );
  }
}
