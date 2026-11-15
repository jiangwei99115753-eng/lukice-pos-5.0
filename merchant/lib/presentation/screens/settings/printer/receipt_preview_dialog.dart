import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/printer/receipt_builder_service.dart';
import '../../../../domain/entities/receipt_shop_info.dart';
import '../../../../domain/entities/sale_entity.dart';
import '../../../../domain/entities/sale_item_entity.dart';
import '../../../providers/auth/auth_notifier.dart';
import '../../../providers/locale/locale_notifier.dart';
import '../../../widgets/receipt_paper_preview.dart';

/// On-screen sample receipt (same plain-text layout as built-in thermal print).
class ReceiptPreviewDialog {
  ReceiptPreviewDialog._();

  static Future<void> show(BuildContext context, {required WidgetRef ref}) {
    final s = ref.read(appStringsProvider);
    final session = ref.read(authNotifierProvider).session;
    final shop = ReceiptShopInfo(
      merchantName: (session?.user.displayName.trim().isNotEmpty ?? false)
          ? session!.user.displayName.trim()
          : (session?.merchantName.trim() ?? ''),
      merchantPhone: (session?.user.phone.trim().isNotEmpty ?? false)
          ? session!.user.phone.trim()
          : (session?.merchantPhone.trim() ?? ''),
    );

    final now = DateTime.now();
    final sample = SaleEntity(
      id: 'preview-sample',
      eventType: LedgerEventType.sale,
      orderNo: 'SAMPLE-001',
      deviceId: session?.device.id ?? 'device',
      userId: session?.user.id ?? 'user',
      items: const [
        SaleItemEntity(
          id: 'i1',
          productId: 'p-bev-pepsi-cola-7up-schweppes',
          service: 'Pepsi / Cola / 7UP / Schweppes',
          quantity: 2,
          price: 15000,
          total: 30000,
        ),
        SaleItemEntity(
          id: 'i2',
          productId: 'p-bev-beerlao-small',
          service: 'Beer Lao (small / small can)',
          quantity: 1,
          price: 20000,
          total: 20000,
        ),
        SaleItemEntity(
          id: 'i3',
          productId: 'p-bev-water-medium',
          service: 'Medium bottled Water',
          quantity: 1,
          price: 5000,
          total: 5000,
        ),
      ],
      subtotal: 55000,
      discountType: DiscountType.percentage,
      discountValue: 10,
      discountAmount: 5500,
      total: 49500,
      paymentMethod: PaymentMethod.cash,
      receivedAmount: 50000,
      changeAmount: 500,
      vipNumber: null,
      note: 'Sample with 10% discount',
      createdAt: now,
      syncStatus: SaleSyncStatus.pending,
    );

    final text = ReceiptBuilderService.buildSaleReceiptPlainText(sample, shop: shop);

    return showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380, maxHeight: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.receiptPreview,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                        tooltip: s.close,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: ReceiptPaperPreview(bodyText: text),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    s.receiptPreviewBuiltInHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(s.close),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
