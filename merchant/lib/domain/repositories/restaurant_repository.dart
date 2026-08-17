import '../../domain/entities/open_order_entity.dart';
import '../../domain/entities/product_entity.dart';

abstract class RestaurantRepository {
  Future<List<RestaurantTableEntity>> listTables(String userId);

  /// Seeds default numbered tables when the merchant has none configured.
  Future<List<RestaurantTableEntity>> ensureDefaultTables(String userId);

  Future<RestaurantTableEntity> addTable({
    required String userId,
    required String name,
  });

  Future<RestaurantTableEntity> renameTable({
    required String userId,
    required String tableId,
    required String newName,
  });

  Future<List<OpenOrderEntity>> listOpenOrders(String userId);

  Future<OpenOrderEntity?> getOpenOrder(String orderId);

  Future<OpenOrderEntity> openTable({
    required String userId,
    required String deviceId,
    required String tableName,
    String? tableId,
    int? guestCount,
    String? note,
  });

  Future<OpenOrderItemEntity> addItem({
    required String orderId,
    required ProductEntity product,
    double quantity = 1,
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

  Future<OpenOrderEntity> transferOrder({
    required String orderId,
    required String newTableName,
    String? newTableId,
  });

  Future<void> markItemsSentToKitchen(List<String> itemIds);
}
