import '../../../domain/entities/settlement_entity.dart';
import '../../models/settlement_batch_model.dart';

abstract class SettlementLocalDatasource {
  /// Open obligations derived from local sales: items flagged for settlement
  /// whose settled quantity is still below the sold quantity.
  Future<List<OpenSettlementItemEntity>> listOpen({
    required String userId,
    String? fromDate,
    String? toDate,
    String? supplierName,
  });

  /// Writes the batch, its lines and the derived expense, then queues upload.
  Future<void> createBatch(SettlementBatchModel batch);

  Future<List<SettlementBatchModel>> getPendingBatches({
    required String userId,
    int limit = 20,
  });

  Future<void> markSynced({
    required String batchId,
    required DateTime uploadedAt,
  });

  Future<void> markFailed({
    required String batchId,
    required String error,
    DateTime? nextAttemptAt,
  });
}

abstract class SettlementRemoteDatasource {
  Future<List<OpenSettlementItemEntity>> listOpen({
    required String token,
    String? fromDate,
    String? toDate,
    String? supplierName,
    bool companyScope = false,
  });

  Future<Map<String, dynamic>> uploadSettlement({
    required String token,
    required SettlementBatchModel batch,
  });
}
