import 'package:equatable/equatable.dart';

import 'product_entity.dart';

class CartItemEntity extends Equatable {
  final ProductEntity product;
  final double quantity;
  final String? techNo;
  final String? techName;
  final double? commissionAmount;
  final String? serviceType;

  const CartItemEntity({
    required this.product,
    required this.quantity,
    this.techNo,
    this.techName,
    this.commissionAmount,
    this.serviceType,
  });

  double get total => product.effectivePrice * quantity;

  CartItemEntity copyWith({
    double? quantity,
    String? techNo,
    String? techName,
    double? commissionAmount,
    String? serviceType,
  }) {
    return CartItemEntity(
      product: product,
      quantity: quantity ?? this.quantity,
      techNo: techNo ?? this.techNo,
      techName: techName ?? this.techName,
      commissionAmount: commissionAmount ?? this.commissionAmount,
      serviceType: serviceType ?? this.serviceType,
    );
  }

  @override
  List<Object?> get props => [
        product,
        quantity,
        techNo,
        techName,
        commissionAmount,
        serviceType,
      ];
}
