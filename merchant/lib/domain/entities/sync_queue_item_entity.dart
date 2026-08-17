import 'package:equatable/equatable.dart';

class SyncQueueItemEntity extends Equatable {
  final String id;
  final String entityType;
  final String entityId;
  final String status;
  final int attempts;
  final String? lastError;
  final DateTime? nextAttemptAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SyncQueueItemEntity({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.status,
    required this.attempts,
    required this.createdAt,
    required this.updatedAt,
    this.lastError,
    this.nextAttemptAt,
  });

  bool get isFailed => status == 'failed';

  String get typeLabel => switch (entityType) {
        'sale' => 'Sale/Refund',
        'expense' => 'Expense',
        'fx_exchange' => 'Exchange',
        _ => entityType,
      };

  @override
  List<Object?> get props => [
        id,
        entityType,
        entityId,
        status,
        attempts,
        lastError,
        nextAttemptAt,
        createdAt,
        updatedAt,
      ];
}
