import 'package:flutter_test/flutter_test.dart';

import 'package:lukice_pos/data/models/sale_item_model.dart';
import 'package:lukice_pos/data/models/sale_model.dart';
import 'package:lukice_pos/domain/entities/sale_entity.dart';

void main() {
  test('serializes payment and discount using legacy POS values', () {
    final sale = SaleModel(
      id: 'sale-id',
      eventType: LedgerEventType.sale,
      orderNo: '20260730-0001',
      deviceId: 'device-id',
      userId: 'user-id',
      items: const [
        SaleItemModel(
          id: 'item-id',
          productId: 'product-id',
          service: 'Island Tour',
          quantity: 1,
          price: 1000,
          total: 1000,
        ),
      ],
      subtotal: 1000,
      discountType: DiscountType.finalAmount,
      discountValue: 900,
      discountAmount: 100,
      total: 900,
      paymentMethod: PaymentMethod.transfer,
      receivedAmount: 900,
      changeAmount: 0,
      createdAt: DateTime.utc(2026, 7, 30),
      syncStatus: SaleSyncStatus.pending,
    );

    final json = sale.toJson();

    expect(json['discountType'], 'final');
    expect(json['paymentMethod'], 'Transfer');
    expect(SaleModel.fromJson(json).discountType, DiscountType.finalAmount);
    expect(SaleModel.fromJson(json).paymentMethod, PaymentMethod.transfer);
  });
}
