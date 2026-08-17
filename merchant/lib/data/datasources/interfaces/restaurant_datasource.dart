import '../../../domain/entities/product_entity.dart';
import '../../models/open_order_model.dart';

abstract class RestaurantLocalDatasource {
  Future<List<RestaurantTableModel>> listTables(String userId);

  Future<void> upsertTables(List<RestaurantTableModel> tables);

  /// Add a named table (e.g. 包间 VIP1). Throws if name already exists.
  Future<RestaurantTableModel> addTable({
    required String userId,
    required String name,
    int? sortOrder,
  });

  /// Rename catalog table; also renames any open order on that table.
  Future<RestaurantTableModel> renameTable({
    required String userId,
    required String tableId,
    required String newName,
  });

  Future<List<OpenOrderModel>> listOpenOrders(String userId);

  Future<OpenOrderModel?> getOpenOrder(String orderId);

  Future<OpenOrderModel?> findOpenByTable({
    required String userId,
    required String tableName,
  });

  Future<OpenOrderModel> openTable({
    required String userId,
    required String deviceId,
    required String tableName,
    String? tableId,
    int? guestCount,
    String? note,
  });

  Future<OpenOrderItemModel> addItem({
    required String orderId,
    required ProductEntity product,
    required double quantity,
    String? note,
  });

  Future<void> setItemQuantity({
    required String itemId,
    required double quantity,
  });

  Future<void> removeItem(String itemId);

  Future<void> closeOrder({
    required String orderId,
    required String saleId,
  });

  Future<void> cancelOrder(String orderId);

  Future<OpenOrderModel> transferOrder({
    required String orderId,
    required String newTableName,
    String? newTableId,
  });

  Future<void> markItemsSentToKitchen(List<String> itemIds);
}
