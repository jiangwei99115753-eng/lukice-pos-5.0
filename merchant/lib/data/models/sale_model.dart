import '../../domain/entities/sale_entity.dart';
import 'sale_item_model.dart';

class SaleModel extends SaleEntity {
  const SaleModel({
    required super.id,
    required super.eventType,
    required super.orderNo,
    required super.deviceId,
    required super.userId,
    required super.items,
    required super.subtotal,
    required super.discountType,
    required super.discountValue,
    required super.discountAmount,
    required super.total,
    required super.paymentMethod,
    required super.receivedAmount,
    required super.changeAmount,
    required super.createdAt,
    required super.syncStatus,
    super.originalSaleId,
    super.vipUserId,
    super.vipNumber,
    super.note,
    super.reason,
    super.uploadedAt,
  });

  factory SaleModel.fromJson(Map<String, dynamic> json) {
    return SaleModel(
      id: json['id'] as String,
      eventType: LedgerEventType.values.byName(json['eventType'] as String),
      originalSaleId: _optionalString(json['originalSaleId']),
      orderNo: json['orderNo'] as String,
      deviceId: json['deviceId'] as String,
      userId: json['userId'] as String,
      vipUserId: _optionalString(json['vipUserId']),
      vipNumber: _optionalString(json['vipNumber']),
      items: (json['items'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(SaleItemModel.fromJson)
          .toList(growable: false),
      subtotal: _asDouble(json['subtotal']),
      discountType: _discountTypeFromJson(json['discountType'] as String),
      discountValue: _asDouble(json['discountValue']),
      discountAmount: _asDouble(json['discountAmount']),
      total: _asDouble(json['total']),
      paymentMethod: _paymentMethodFromJson(json['paymentMethod'] as String),
      receivedAmount: _asDouble(json['receivedAmount']),
      changeAmount: _asDouble(json['changeAmount']),
      note: _optionalString(json['note']),
      reason: _optionalString(json['reason']),
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      syncStatus: SaleSyncStatus.values.byName(json['syncStatus'] as String? ?? SaleSyncStatus.pending.name),
      uploadedAt: _optionalDateTime(json['uploadedAt']),
    );
  }

  factory SaleModel.fromEntity(SaleEntity entity) {
    return SaleModel(
      id: entity.id,
      eventType: entity.eventType,
      originalSaleId: entity.originalSaleId,
      orderNo: entity.orderNo,
      deviceId: entity.deviceId,
      userId: entity.userId,
      vipUserId: entity.vipUserId,
      vipNumber: entity.vipNumber,
      items: entity.items.map(SaleItemModel.fromEntity).toList(growable: false),
      subtotal: entity.subtotal,
      discountType: entity.discountType,
      discountValue: entity.discountValue,
      discountAmount: entity.discountAmount,
      total: entity.total,
      paymentMethod: entity.paymentMethod,
      receivedAmount: entity.receivedAmount,
      changeAmount: entity.changeAmount,
      note: entity.note,
      reason: entity.reason,
      createdAt: entity.createdAt,
      syncStatus: entity.syncStatus,
      uploadedAt: entity.uploadedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'eventType': eventType.name,
      'originalSaleId': originalSaleId,
      'orderNo': orderNo,
      'deviceId': deviceId,
      'userId': userId,
      'vipUserId': vipUserId,
      'vipNumber': vipNumber,
      'items': items.map((item) => SaleItemModel.fromEntity(item).toJson()).toList(growable: false),
      'subtotal': subtotal,
      'discountType': _discountTypeToJson(discountType),
      'discountValue': discountValue,
      'discountAmount': discountAmount,
      'total': total,
      'paymentMethod': _paymentMethodToJson(paymentMethod),
      'receivedAmount': receivedAmount,
      'changeAmount': changeAmount,
      'note': note,
      'reason': reason,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'syncStatus': syncStatus.name,
      'uploadedAt': uploadedAt?.toUtc().toIso8601String(),
    };
  }

  SaleModel copyWith({
    String? orderNo,
    SaleSyncStatus? syncStatus,
    DateTime? uploadedAt,
  }) {
    return SaleModel(
      id: id,
      eventType: eventType,
      originalSaleId: originalSaleId,
      orderNo: orderNo ?? this.orderNo,
      deviceId: deviceId,
      userId: userId,
      vipUserId: vipUserId,
      vipNumber: vipNumber,
      items: items,
      subtotal: subtotal,
      discountType: discountType,
      discountValue: discountValue,
      discountAmount: discountAmount,
      total: total,
      paymentMethod: paymentMethod,
      receivedAmount: receivedAmount,
      changeAmount: changeAmount,
      note: note,
      reason: reason,
      createdAt: createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      uploadedAt: uploadedAt ?? this.uploadedAt,
    );
  }

  static double _asDouble(Object? value) => value is num ? value.toDouble() : double.parse(value as String);

  static String? _optionalString(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static DateTime? _optionalDateTime(Object? value) {
    final text = _optionalString(value);
    return text == null ? null : DateTime.parse(text).toUtc();
  }

  static String _discountTypeToJson(DiscountType type) {
    return switch (type) {
      DiscountType.none => 'none',
      DiscountType.vip => 'vip',
      DiscountType.fixedAmount => 'fixed',
      DiscountType.percentage => 'percentage',
      DiscountType.finalAmount => 'final',
    };
  }

  static DiscountType _discountTypeFromJson(String value) {
    return switch (value) {
      'vip' => DiscountType.vip,
      'fixed' || 'fixedAmount' => DiscountType.fixedAmount,
      'percentage' => DiscountType.percentage,
      'final' || 'finalAmount' => DiscountType.finalAmount,
      _ => DiscountType.none,
    };
  }

  static String _paymentMethodToJson(PaymentMethod method) {
    return switch (method) {
      PaymentMethod.cash => 'Cash',
      PaymentMethod.card => 'Card',
      PaymentMethod.transfer => 'Transfer',
    };
  }

  static PaymentMethod _paymentMethodFromJson(String value) {
    return switch (value.toLowerCase()) {
      'card' => PaymentMethod.card,
      'transfer' || 'banktransfer' => PaymentMethod.transfer,
      _ => PaymentMethod.cash,
    };
  }
}
