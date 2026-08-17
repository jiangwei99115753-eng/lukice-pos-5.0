import 'package:equatable/equatable.dart';

import 'sale_entity.dart';

enum ExpenseSyncStatus { pending, synced, failed }

class ExpenseEntity extends Equatable {
  final String id;
  final String deviceId;
  final String userId;
  final DateTime date;
  final String type;
  final String? category;
  final double amount;
  final PaymentMethod paymentMethod;
  final String? note;
  final DateTime createdAt;
  final ExpenseSyncStatus syncStatus;
  final DateTime? uploadedAt;

  const ExpenseEntity({
    required this.id,
    required this.deviceId,
    required this.userId,
    required this.date,
    required this.type,
    required this.amount,
    required this.paymentMethod,
    required this.createdAt,
    required this.syncStatus,
    this.category,
    this.note,
    this.uploadedAt,
  });

  @override
  List<Object?> get props => [
        id,
        deviceId,
        userId,
        date,
        type,
        category,
        amount,
        paymentMethod,
        note,
        createdAt,
        syncStatus,
        uploadedAt,
      ];
}
