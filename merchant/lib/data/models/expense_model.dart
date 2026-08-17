import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/sale_entity.dart';

class ExpenseModel extends ExpenseEntity {
  const ExpenseModel({
    required super.id,
    required super.deviceId,
    required super.userId,
    required super.date,
    required super.type,
    required super.amount,
    required super.paymentMethod,
    required super.createdAt,
    required super.syncStatus,
    super.category,
    super.note,
    super.uploadedAt,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] as String,
      deviceId: json['deviceId'] as String,
      userId: json['userId'] as String,
      date: DateTime.parse(json['date'] as String),
      type: json['type'] as String,
      category: _optionalString(json['category']),
      amount: _asDouble(json['amount']),
      paymentMethod: _paymentMethodFromJson(json['paymentMethod'] as String),
      note: _optionalString(json['note']),
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      syncStatus: ExpenseSyncStatus.values.byName(json['syncStatus'] as String? ?? ExpenseSyncStatus.pending.name),
      uploadedAt: _optionalDateTime(json['uploadedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'deviceId': deviceId,
      'userId': userId,
      'date': date.toIso8601String(),
      'type': type,
      'category': category,
      'amount': amount,
      'paymentMethod': _paymentMethodToJson(paymentMethod),
      'note': note,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'syncStatus': syncStatus.name,
      'uploadedAt': uploadedAt?.toUtc().toIso8601String(),
    };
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
      'transfer' => PaymentMethod.transfer,
      _ => PaymentMethod.cash,
    };
  }
}
