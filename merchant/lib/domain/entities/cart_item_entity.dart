import 'package:equatable/equatable.dart';

import 'product_entity.dart';

class CartItemEntity extends Equatable {
  final ProductEntity product;
  final double quantity;

  const CartItemEntity({
    required this.product,
    required this.quantity,
  });

  double get total => product.effectivePrice * quantity;

  CartItemEntity copyWith({double? quantity}) {
    return CartItemEntity(
      product: product,
      quantity: quantity ?? this.quantity,
    );
  }

  @override
  List<Object?> get props => [product, quantity];
}
