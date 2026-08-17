import '../../core/common/result.dart';
import '../entities/sale_entity.dart';
import '../usecases/params/create_sale_params.dart';
import '../usecases/params/refund_sale_params.dart';

abstract class SalesRepository {
  Future<Result<SaleEntity>> createSale(CreateSaleParams params);

  Future<Result<int>> syncPendingSales();

  Future<Result<List<SaleEntity>>> getTransactions({
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    int limit = 50,
    int offset = 0,
  });

  Future<Result<Set<String>>> findRefundedOriginalSaleIds(List<String> saleIds);

  Future<Result<SaleEntity>> refundSale(RefundSaleParams params);

  /// Net sold qty by product id for the signed-in merchant (local ledger).
  Future<Map<String, double>> productSoldQuantities();

  /// Test helper: clear local sales data for the signed-in merchant (not Google).
  Future<Result<void>> clearLocalSalesData();
}
