import '../../domain/entities/settlement_entity.dart';

/// A posted settlement, kept locally and queued for upload.
class SettlementBatchModel {
  final String id;
  final String userId;
  final String deviceId;
  final String supplierName;
  final String settleDate;
  final String paymentMethod;
  final double totalAmount;
  final String expenseId;
  final String? note;
  final DateTime createdAt;
  final List<SettlementLineDraft> lines;

  const SettlementBatchModel({
    required this.id,
    required this.userId,
    required this.deviceId,
    required this.supplierName,
    required this.settleDate,
    required this.paymentMethod,
    required this.totalAmount,
    required this.expenseId,
    required this.note,
    required this.createdAt,
    required this.lines,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'deviceId': deviceId,
      'supplierName': supplierName,
      'settleDate': settleDate,
      'paymentMethod': paymentMethod,
      'totalAmount': totalAmount,
      'expenseId': expenseId,
      'note': note,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'lines': lines
          .map(
            (line) => {
              'obligationId': line.obligationId,
              'saleId': line.saleId,
              'saleItemId': line.saleItemId,
              'productId': line.productId,
              'productName': line.productName,
              'supplierName': line.supplierName,
              'settleQty': line.settleQty,
              'settleUnitPrice': line.settleUnitPrice,
              'settleAmount': line.settleAmount,
            },
          )
          .toList(growable: false),
    };
  }

  factory SettlementBatchModel.fromJson(Map<String, dynamic> json) {
    return SettlementBatchModel(
      id: json['id'] as String,
      userId: json['userId'] as String,
      deviceId: json['deviceId'] as String,
      supplierName: json['supplierName'] as String? ?? '',
      settleDate: json['settleDate'] as String,
      paymentMethod: json['paymentMethod'] as String,
      totalAmount: _asDouble(json['totalAmount']),
      expenseId: json['expenseId'] as String? ?? '',
      note: json['note'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      lines: (json['lines'] as List<dynamic>? ?? const [])
          .map((raw) {
            final line = Map<String, dynamic>.from(raw as Map);
            return SettlementLineDraft(
              obligationId: line['obligationId'] as String? ?? '',
              saleId: line['saleId'] as String? ?? '',
              saleItemId: line['saleItemId'] as String? ?? '',
              productId: line['productId'] as String? ?? '',
              productName: line['productName'] as String? ?? '',
              supplierName: line['supplierName'] as String? ?? '',
              settleQty: _asDouble(line['settleQty']),
              settleUnitPrice: _asDouble(line['settleUnitPrice']),
            );
          })
          .toList(growable: false),
    );
  }

  static double _asDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
