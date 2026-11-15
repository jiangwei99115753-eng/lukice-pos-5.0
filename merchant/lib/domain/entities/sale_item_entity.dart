import 'package:equatable/equatable.dart';

class SaleItemEntity extends Equatable {
  final String id;
  final String? productId;
  final String service;
  final double quantity;
  final double price;
  final double total;
  final String? note;
  final bool requiresSettlement;
  final String? supplierName;
  final double? supplierCost;
  final String? techNo;
  final String? techName;
  final double? commissionAmount;
  final String? serviceType;

  const SaleItemEntity({
    required this.id,
    required this.service,
    required this.quantity,
    required this.price,
    required this.total,
    this.productId,
    this.note,
    this.requiresSettlement = false,
    this.supplierName,
    this.supplierCost,
    this.techNo,
    this.techName,
    this.commissionAmount,
    this.serviceType,
  });

  @override
  List<Object?> get props => [
        id,
        productId,
        service,
        quantity,
        price,
        total,
        note,
        requiresSettlement,
        supplierName,
        supplierCost,
        techNo,
        techName,
        commissionAmount,
        serviceType,
      ];
}
