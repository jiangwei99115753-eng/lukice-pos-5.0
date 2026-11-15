import '../../domain/entities/sync_queue_item_entity.dart';

class SyncQueueItemModel extends SyncQueueItemEntity {
  const SyncQueueItemModel({
    required super.id,
    required super.entityType,
    required super.entityId,
    required super.status,
    required super.attempts,
    required super.createdAt,
    required super.updatedAt,
    super.lastError,
    super.nextAttemptAt,
    super.amount,
    super.detail,
  });

  factory SyncQueueItemModel.fromDatabase(Map<String, Object?> row) {
    return SyncQueueItemModel(
      id: row['id'] as String,
      entityType: row['entityType'] as String,
      entityId: row['entityId'] as String,
      status: row['status'] as String,
      attempts: (row['attempts'] as num?)?.toInt() ?? 0,
      lastError: row['lastError'] as String?,
      nextAttemptAt: _parseDate(row['nextAttemptAt'] as String?),
      createdAt: DateTime.parse(row['createdAt'] as String),
      updatedAt: DateTime.parse(row['updatedAt'] as String),
    );
  }

  factory SyncQueueItemModel.fromDatabaseEnriched(Map<String, Object?> row) {
    final amountRaw = row['amount'];
    final amount = amountRaw is num ? amountRaw.toDouble() : null;
    final detailRaw = row['detail'];
    final detail = detailRaw == null ? null : detailRaw.toString().trim();
    return SyncQueueItemModel(
      id: row['id'] as String,
      entityType: row['entityType'] as String,
      entityId: row['entityId'] as String,
      status: row['status'] as String,
      attempts: (row['attempts'] as num?)?.toInt() ?? 0,
      lastError: row['lastError'] as String?,
      nextAttemptAt: _parseDate(row['nextAttemptAt'] as String?),
      createdAt: DateTime.parse(row['createdAt'] as String),
      updatedAt: DateTime.parse(row['updatedAt'] as String),
      amount: amount,
      detail: detail == null || detail.isEmpty ? null : detail,
    );
  }

  SyncQueueItemEntity toEntity() {
    return SyncQueueItemEntity(
      id: id,
      entityType: entityType,
      entityId: entityId,
      status: status,
      attempts: attempts,
      lastError: lastError,
      nextAttemptAt: nextAttemptAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      amount: amount,
      detail: detail,
    );
  }

  static DateTime? _parseDate(String? value) {
    return value == null || value.isEmpty ? null : DateTime.tryParse(value);
  }
}
