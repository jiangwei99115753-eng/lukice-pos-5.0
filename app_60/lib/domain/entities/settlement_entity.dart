import 'package:equatable/equatable.dart';

class OpenSettlementItemEntity extends Equatable {
  final String id;
  final String saleId;
  final String saleItemId;
  final String orderNo;
  final String? saleNote;
  final String productId;
  final String productName;
  final double qty;
  final double settledQty;
  final double remainQty;
  final String soldAt;
  final String supplierName;
  final double defaultCost;
  final double remainAmount;
  final String status;
  final String userId;

  const OpenSettlementItemEntity({
    required this.id,
    required this.saleId,
    required this.saleItemId,
    required this.orderNo,
    required this.productId,
    required this.productName,
    required this.qty,
    required this.settledQty,
    required this.remainQty,
    required this.soldAt,
    required this.supplierName,
    required this.defaultCost,
    required this.remainAmount,
    required this.status,
    required this.userId,
    this.saleNote,
  });

  @override
  List<Object?> get props => [id, saleItemId, remainQty, defaultCost, status, saleNote];
}

class SettlementLineDraft {
  /// Server obligation id when known. Empty for locally derived obligations,
  /// where the server matches on [saleItemId] instead.
  final String obligationId;
  final String saleId;
  final String saleItemId;
  final String productId;
  final String productName;
  final String supplierName;
  final double settleQty;
  final double settleUnitPrice;

  const SettlementLineDraft({
    required this.obligationId,
    required this.settleQty,
    required this.settleUnitPrice,
    this.saleId = '',
    this.saleItemId = '',
    this.productId = '',
    this.productName = '',
    this.supplierName = '',
  });

  double get settleAmount => settleQty * settleUnitPrice;
}
