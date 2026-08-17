import '../../domain/entities/sync_status_entity.dart';

class SyncStatusModel extends SyncStatusEntity {
  const SyncStatusModel({
    required super.pendingSales,
    required super.pendingExpenses,
    required super.failedItems,
    super.lastAttemptAt,
    super.lastCompletedAt,
  });

  SyncStatusEntity toEntity() {
    return SyncStatusEntity(
      pendingSales: pendingSales,
      pendingExpenses: pendingExpenses,
      failedItems: failedItems,
      lastAttemptAt: lastAttemptAt,
      lastCompletedAt: lastCompletedAt,
    );
  }
}
