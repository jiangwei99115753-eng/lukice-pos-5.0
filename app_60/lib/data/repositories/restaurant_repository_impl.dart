import 'package:uuid/uuid.dart';

import '../../domain/entities/open_order_entity.dart';
import '../../domain/entities/product_entity.dart';
import '../../domain/repositories/restaurant_repository.dart';
import '../datasources/interfaces/restaurant_datasource.dart';
import '../models/open_order_model.dart';

class RestaurantRepositoryImpl implements RestaurantRepository {
  final RestaurantLocalDatasource _local;
  final _uuid = const Uuid();

  RestaurantRepositoryImpl(this._local);

  @override
  Future<List<RestaurantTableEntity>> listTables(String userId) {
    return _local.listTables(userId);
  }

  @override
  Future<List<RestaurantTableEntity>> ensureDefaultTables(String userId) async {
    final existing = await _local.listTables(userId);
    if (existing.isNotEmpty) {
      return existing;
    }
    final seeded = List<RestaurantTableModel>.generate(12, (index) {
      final n = index + 1;
      return RestaurantTableModel(
        id: _uuid.v4(),
        userId: userId,
        name: '$n',
        sortOrder: n,
      );
    });
    await _local.upsertTables(seeded);
    return seeded;
  }

  @override
  Future<RestaurantTableEntity> addTable({
    required String userId,
    required String name,
  }) {
    return _local.addTable(userId: userId, name: name);
  }

  @override
  Future<RestaurantTableEntity> renameTable({
    required String userId,
    required String tableId,
    required String newName,
  }) {
    return _local.renameTable(
      userId: userId,
      tableId: tableId,
      newName: newName,
    );
  }

  @override
  Future<List<OpenOrderEntity>> listOpenOrders(String userId) {
    return _local.listOpenOrders(userId);
  }

  @override
  Future<OpenOrderEntity?> getOpenOrder(String orderId) {
    return _local.getOpenOrder(orderId);
  }

  @override
  Future<OpenOrderEntity> openTable({
    required String userId,
    required String deviceId,
    required String tableName,
    String? tableId,
    int? guestCount,
    String? note,
  }) {
    return _local.openTable(
      userId: userId,
      deviceId: deviceId,
      tableName: tableName,
      tableId: tableId,
      guestCount: guestCount,
      note: note,
    );
  }

  @override
  Future<OpenOrderItemEntity> addItem({
    required String orderId,
    required ProductEntity product,
    double quantity = 1,
    String? note,
  }) {
    return _local.addItem(
      orderId: orderId,
      product: product,
      quantity: quantity,
      note: note,
    );
  }

  @override
  Future<void> setItemQuantity({
    required String itemId,
    required double quantity,
  }) {
    return _local.setItemQuantity(itemId: itemId, quantity: quantity);
  }

  @override
  Future<void> removeItem(String itemId) => _local.removeItem(itemId);

  @override
  Future<void> closeOrder({
    required String orderId,
    required String saleId,
  }) {
    return _local.closeOrder(orderId: orderId, saleId: saleId);
  }

  @override
  Future<void> cancelOrder(String orderId) => _local.cancelOrder(orderId);

  @override
  Future<OpenOrderEntity> transferOrder({
    required String orderId,
    required String newTableName,
    String? newTableId,
  }) {
    return _local.transferOrder(
      orderId: orderId,
      newTableName: newTableName,
      newTableId: newTableId,
    );
  }

  @override
  Future<void> markItemsSentToKitchen(List<String> itemIds) {
    return _local.markItemsSentToKitchen(itemIds);
  }
}
