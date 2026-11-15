import '../../core/common/result.dart';
import '../entities/sync_queue_item_entity.dart';
import '../entities/sync_status_entity.dart';

abstract class SyncRepository {
  Future<Result<SyncStatusEntity>> getStatus();

  Future<Result<List<SyncQueueItemEntity>>> listFailedItems();

  Future<Result<List<SyncQueueItemEntity>>> listUnuploadedItems();

  Future<Result<void>> retryFailedItems();

  Future<Result<void>> markAttempt(DateTime attemptedAt);

  Future<Result<void>> markCompleted(DateTime completedAt);
}
