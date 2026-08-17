import 'package:flutter_test/flutter_test.dart';

import 'package:lukice_pos/core/services/sales/sale_pricing_service.dart';
import 'package:lukice_pos/domain/entities/sale_entity.dart';

void main() {
  test('calculates the default VIP discount at fifteen percent', () {
    final discount = SalePricingService.discountAmount(
      subtotal: 1000,
      type: DiscountType.vip,
      value: 15,
    );

    expect(discount, 150);
    expect(
      SalePricingService.total(subtotal: 1000, type: DiscountType.vip, value: 15),
      850,
    );
  });

  test('uses the stored VIP percentage when it differs from default', () {
    expect(
      SalePricingService.discountAmount(
        subtotal: 1000,
        type: DiscountType.vip,
        value: 20,
      ),
      200,
    );
  });

  test('supports fixed percentage and final amount discounts', () {
    expect(
      SalePricingService.discountAmount(
        subtotal: 800,
        type: DiscountType.fixedAmount,
        value: 50,
      ),
      50,
    );
    expect(
      SalePricingService.discountAmount(
        subtotal: 800,
        type: DiscountType.percentage,
        value: 10,
      ),
      80,
    );
    expect(
      SalePricingService.discountAmount(
        subtotal: 800,
        type: DiscountType.finalAmount,
        value: 600,
      ),
      200,
    );
  });

  test('discount cannot reduce total below zero', () {
    expect(
      SalePricingService.total(
        subtotal: 100,
        type: DiscountType.fixedAmount,
        value: 500,
      ),
      0,
    );
  });
}
