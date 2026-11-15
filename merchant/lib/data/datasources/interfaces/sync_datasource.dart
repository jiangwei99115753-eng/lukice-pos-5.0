import '../../models/sync_queue_item_model.dart';
import '../../models/sync_status_model.dart';

abstract class SyncLocalDatasource {
  Future<SyncStatusModel> getStatus(String userId);

  Future<List<SyncQueueItemModel>> listFailedItems(String userId);

  Future<List<SyncQueueItemModel>> listUnuploadedItems(String userId);

  Future<void> retryFailedItems(String userId);

  Future<void> markAttempt(DateTime attemptedAt);

  Future<void> markCompleted(DateTime completedAt);
}
