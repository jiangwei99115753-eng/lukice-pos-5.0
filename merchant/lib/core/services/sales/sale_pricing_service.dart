import 'dart:math';

import '../../../domain/entities/sale_entity.dart';

class SalePricingService {
  SalePricingService._();

  static double discountAmount({
    required double subtotal,
    required DiscountType type,
    required double value,
  }) {
    final amount = switch (type) {
      DiscountType.none => 0.0,
      DiscountType.vip => subtotal * value / 100,
      DiscountType.fixedAmount => value,
      DiscountType.percentage => subtotal * value / 100,
      DiscountType.finalAmount => subtotal - value,
    };

    return money(amount.clamp(0, subtotal).toDouble());
  }

  static double total({
    required double subtotal,
    required DiscountType type,
    required double value,
  }) {
    return money(max(0, subtotal - discountAmount(subtotal: subtotal, type: type, value: value)));
  }

  static double money(double value) => double.parse(value.toStringAsFixed(2));
}
