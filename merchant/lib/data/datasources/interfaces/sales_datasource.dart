import '../../models/sale_model.dart';

abstract class SalesLocalDatasource {
  Future<SaleModel> createSale(SaleModel sale);

  Future<SaleModel> createRefund(SaleModel refund);

  Future<SaleModel?> getSale({
    required String id,
    required String userId,
  });

  Future<List<SaleModel>> getTransactions({
    required String userId,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    int limit = 50,
    int offset = 0,
  });

  Future<Set<String>> findRefundedOriginalSaleIds({
    required String userId,
    required List<String> saleIds,
  });

  Future<List<SaleModel>> getPendingSales({
    required String userId,
    int limit = 20,
  });

  Future<void> markSynced({
    required String saleId,
    required DateTime uploadedAt,
  });

  Future<void> markFailed({
    required String saleId,
    required String error,
    DateTime? nextAttemptAt,
  });

  /// Net sold quantity by productId (sales minus refunds) for [userId].
  Future<Map<String, double>> productSoldQuantities(String userId);

  /// Test helper: wipe local sales / open tables / settlements for [userId].
  Future<void> clearLocalSalesData(String userId);
}

abstract class SalesRemoteDatasource {
  Future<DateTime> uploadSale({
    required String token,
    required SaleModel sale,
  });

  Future<List<SaleUploadResult>> uploadSalesBatch({
    required String token,
    required List<SaleModel> sales,
  });
}

class SaleUploadResult {
  const SaleUploadResult({
    required this.id,
    this.uploadedAt,
    this.duplicate = false,
    this.error,
  });

  final String id;
  final DateTime? uploadedAt;
  final bool duplicate;
  final String? error;

  bool get ok => error == null && uploadedAt != null;
}
