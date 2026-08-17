import 'package:equatable/equatable.dart';

import 'sale_item_entity.dart';

enum LedgerEventType { sale, refund }

enum DiscountType { none, vip, fixedAmount, percentage, finalAmount }

enum PaymentMethod { cash, card, transfer }

enum SaleSyncStatus { pending, synced, failed }

class SaleEntity extends Equatable {
  final String id;
  final LedgerEventType eventType;
  final String? originalSaleId;
  final String orderNo;
  final String deviceId;
  final String userId;
  final String? vipUserId;
  final String? vipNumber;
  final List<SaleItemEntity> items;
  final double subtotal;
  final DiscountType discountType;
  final double discountValue;
  final double discountAmount;
  final double total;
  final PaymentMethod paymentMethod;
  final double receivedAmount;
  final double changeAmount;
  final String? note;
  final String? reason;
  final DateTime createdAt;
  final SaleSyncStatus syncStatus;
  final DateTime? uploadedAt;

  const SaleEntity({
    required this.id,
    required this.eventType,
    required this.orderNo,
    required this.deviceId,
    required this.userId,
    required this.items,
    required this.subtotal,
    required this.discountType,
    required this.discountValue,
    required this.discountAmount,
    required this.total,
    required this.paymentMethod,
    required this.receivedAmount,
    required this.changeAmount,
    required this.createdAt,
    required this.syncStatus,
    this.originalSaleId,
    this.vipUserId,
    this.vipNumber,
    this.note,
    this.reason,
    this.uploadedAt,
  });

  @override
  List<Object?> get props => [
        id,
        eventType,
        originalSaleId,
        orderNo,
        deviceId,
        userId,
        vipUserId,
        vipNumber,
        items,
        subtotal,
        discountType,
        discountValue,
        discountAmount,
        total,
        paymentMethod,
        receivedAmount,
        changeAmount,
        note,
        reason,
        createdAt,
        syncStatus,
        uploadedAt,
      ];
}
