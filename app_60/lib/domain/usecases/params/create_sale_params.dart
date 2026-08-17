import 'package:equatable/equatable.dart';

import '../../entities/cart_item_entity.dart';
import '../../entities/sale_entity.dart';

class CreateSaleParams extends Equatable {
  final List<CartItemEntity> items;
  final DiscountType discountType;
  final double discountValue;
  final PaymentMethod paymentMethod;
  final double receivedAmount;
  final String? vipNumber;
  final String? note;

  const CreateSaleParams({
    required this.items,
    required this.discountType,
    required this.discountValue,
    required this.paymentMethod,
    required this.receivedAmount,
    this.vipNumber,
    this.note,
  });

  @override
  List<Object?> get props => [
        items,
        discountType,
        discountValue,
        paymentMethod,
        receivedAmount,
        vipNumber,
        note,
      ];
}
