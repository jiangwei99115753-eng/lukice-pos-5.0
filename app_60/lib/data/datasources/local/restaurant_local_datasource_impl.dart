import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/entities/open_order_entity.dart';
import '../../../domain/entities/product_entity.dart';
import '../../models/open_order_model.dart';
import '../interfaces/restaurant_datasource.dart';

class RestaurantLocalDatasourceImpl implements RestaurantLocalDatasource {
  final Database _database;
  final _uuid = const Uuid();

  RestaurantLocalDatasourceImpl(this._database);

  @override
  Future<List<RestaurantTableModel>> listTables(String userId) async {
    final rows = await _database.query(
      'RestaurantTable',
      where: 'userId = ? AND active = 1',
      whereArgs: [userId],
      orderBy: 'sortOrder ASC, name ASC',
    );
    return rows.map(RestaurantTableModel.fromDatabase).toList(growable: false);
  }

  @override
  Future<void> upsertTables(List<RestaurantTableModel> tables) async {
    final batch = _database.batch();
    for (final table in tables) {
      batch.insert(
        'RestaurantTable',
        table.toDatabase(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<RestaurantTableModel> addTable({
    required String userId,
    required String name,
    int? sortOrder,
  }) async {
    final normalized = name.trim();
    if (normalized.isEmpty) {
      throw StateError('Table name is required');
    }
    final existing = await _database.query(
      'RestaurantTable',
      where: 'userId = ? AND name = ? AND active = 1',
      whereArgs: [userId, normalized],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw StateError('Table $normalized already exists');
    }
    final rows = await listTables(userId);
    final nextSort = sortOrder ??
        (rows.isEmpty ? 1 : rows.map((t) => t.sortOrder).reduce((a, b) => a > b ? a : b) + 1);
    final table = RestaurantTableModel(
      id: _uuid.v4(),
      userId: userId,
      name: normalized,
      sortOrder: nextSort,
    );
    await _database.insert('RestaurantTable', table.toDatabase());
    return table;
  }

  @override
  Future<RestaurantTableModel> renameTable({
    required String userId,
    required String tableId,
    required String newName,
  }) async {
    final normalized = newName.trim();
    if (normalized.isEmpty) {
      throw StateError('Table name is required');
    }
    final currentRows = await _database.query(
      'RestaurantTable',
      where: 'id = ? AND userId = ?',
      whereArgs: [tableId, userId],
      limit: 1,
    );
    if (currentRows.isEmpty) {
      throw StateError('Table not found');
    }
    final oldName = currentRows.single['name'] as String;
    if (oldName == normalized) {
      return RestaurantTableModel.fromDatabase(currentRows.single);
    }
    final clash = await _database.query(
      'RestaurantTable',
      where: 'userId = ? AND name = ? AND id != ? AND active = 1',
      whereArgs: [userId, normalized, tableId],
      limit: 1,
    );
    if (clash.isNotEmpty) {
      throw StateError('Table $normalized already exists');
    }
    final openOnNew = await findOpenByTable(userId: userId, tableName: normalized);
    if (openOnNew != null) {
      throw StateError('Table $normalized is already open');
    }

    final now = DateTime.now().toUtc().toIso8601String();
    await _database.transaction((txn) async {
      await txn.update(
        'RestaurantTable',
        {'name': normalized},
        where: 'id = ?',
        whereArgs: [tableId],
      );
      await txn.update(
        'OpenOrder',
        {
          'tableName': normalized,
          'tableId': tableId,
          'updatedAt': now,
        },
        where: "userId = ? AND tableName = ? AND status = 'open'",
        whereArgs: [userId, oldName],
      );
    });

    final updated = await _database.query(
      'RestaurantTable',
      where: 'id = ?',
      whereArgs: [tableId],
      limit: 1,
    );
    return RestaurantTableModel.fromDatabase(updated.single);
  }

  @override
  Future<List<OpenOrderModel>> listOpenOrders(String userId) async {
    final rows = await _database.query(
      'OpenOrder',
      where: "userId = ? AND status = 'open'",
      whereArgs: [userId],
      orderBy: 'openedAt ASC',
    );
    final result = <OpenOrderModel>[];
    for (final row in rows) {
      final items = await _itemsFor(row['id'] as String);
      result.add(OpenOrderModel.fromDatabase(row, items: items));
    }
    return result;
  }

  @override
  Future<OpenOrderModel?> getOpenOrder(String orderId) async {
    final rows = await _database.query(
      'OpenOrder',
      where: 'id = ?',
      whereArgs: [orderId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final items = await _itemsFor(orderId);
    return OpenOrderModel.fromDatabase(rows.single, items: items);
  }

  @override
  Future<OpenOrderModel?> findOpenByTable({
    required String userId,
    required String tableName,
  }) async {
    final rows = await _database.query(
      'OpenOrder',
      where: "userId = ? AND tableName = ? AND status = 'open'",
      whereArgs: [userId, tableName.trim()],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final items = await _itemsFor(rows.single['id'] as String);
    return OpenOrderModel.fromDatabase(rows.single, items: items);
  }

  @override
  Future<OpenOrderModel> openTable({
    required String userId,
    required String deviceId,
    required String tableName,
    String? tableId,
    int? guestCount,
    String? note,
  }) async {
    final normalized = tableName.trim();
    if (normalized.isEmpty) {
      throw StateError('Table name is required');
    }
    final existing = await findOpenByTable(userId: userId, tableName: normalized);
    if (existing != null) {
      throw StateError('Table $normalized is already open');
    }

    final now = DateTime.now().toUtc();
    final order = OpenOrderModel(
      id: _uuid.v4(),
      userId: userId,
      deviceId: deviceId,
      tableName: normalized,
      tableId: tableId,
      status: OpenOrderStatus.open,
      guestCount: guestCount,
      note: note,
      openedAt: now,
      updatedAt: now,
    );
    await _database.insert('OpenOrder', order.toDatabase());
    return order;
  }

  @override
  Future<OpenOrderItemModel> addItem({
    required String orderId,
    required ProductEntity product,
    required double quantity,
    String? note,
  }) async {
    if (quantity <= 0) {
      throw StateError('Quantity must be positive');
    }
    final order = await getOpenOrder(orderId);
    if (order == null || order.status != OpenOrderStatus.open) {
      throw StateError('Open order not found');
    }

    // Merge only into a pending kitchen line (sent lines stay for kitchen history).
    OpenOrderItemEntity? same;
    for (final item in order.items) {
      if (item.kitchenStatus == KitchenItemStatus.pending &&
          item.productId == product.id &&
          (item.note ?? '') == (note ?? '')) {
        same = item;
        break;
      }
    }
    if (same != null) {
      await setItemQuantity(itemId: same.id, quantity: same.quantity + quantity);
      final updated = await getOpenOrder(orderId);
      return updated!.items.firstWhere((item) => item.id == same!.id)
          as OpenOrderItemModel;
    }

    final now = DateTime.now().toUtc();
    final unitPrice = product.effectivePrice;
    final item = OpenOrderItemModel(
      id: _uuid.v4(),
      orderId: orderId,
      productId: product.id,
      productName: product.name,
      quantity: quantity,
      unitPrice: unitPrice,
      lineTotal: unitPrice * quantity,
      note: note ?? product.note,
      requiresSettlement: product.requiresSettlement,
      supplierName: product.supplierName,
      supplierCost: product.supplierCost,
      addedAt: now,
      sortIndex: order.items.length,
    );

    await _database.transaction((txn) async {
      await txn.insert('OpenOrderItem', item.toDatabase());
      await txn.update(
        'OpenOrder',
        {'updatedAt': now.toIso8601String()},
        where: 'id = ?',
        whereArgs: [orderId],
      );
    });
    return item;
  }

  @override
  Future<void> setItemQuantity({
    required String itemId,
    required double quantity,
  }) async {
    if (quantity <= 0) {
      await removeItem(itemId);
      return;
    }
    final rows = await _database.query(
      'OpenOrderItem',
      where: 'id = ?',
      whereArgs: [itemId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('Order item not found');
    }
    final row = rows.single;
    final unitPrice = (row['unitPrice'] as num).toDouble();
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.transaction((txn) async {
      await txn.update(
        'OpenOrderItem',
        {
          'quantity': quantity,
          'lineTotal': unitPrice * quantity,
        },
        where: 'id = ?',
        whereArgs: [itemId],
      );
      await txn.update(
        'OpenOrder',
        {'updatedAt': now},
        where: 'id = ?',
        whereArgs: [row['orderId']],
      );
    });
  }

  @override
  Future<void> removeItem(String itemId) async {
    final rows = await _database.query(
      'OpenOrderItem',
      columns: ['orderId'],
      where: 'id = ?',
      whereArgs: [itemId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return;
    }
    final orderId = rows.single['orderId'] as String;
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.transaction((txn) async {
      await txn.delete('OpenOrderItem', where: 'id = ?', whereArgs: [itemId]);
      final remaining = await txn.query(
        'OpenOrderItem',
        columns: ['id'],
        where: 'orderId = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      if (remaining.isEmpty) {
        // Last dish removed → release table (same as Cancel table).
        await txn.update(
          'OpenOrder',
          {
            'status': OpenOrderStatus.cancelled.jsonValue,
            'closedAt': now,
            'updatedAt': now,
          },
          where: "id = ? AND status = 'open'",
          whereArgs: [orderId],
        );
      } else {
        await txn.update(
          'OpenOrder',
          {'updatedAt': now},
          where: 'id = ?',
          whereArgs: [orderId],
        );
      }
    });
  }

  @override
  Future<void> closeOrder({
    required String orderId,
    required String saleId,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final count = await _database.update(
      'OpenOrder',
      {
        'status': OpenOrderStatus.closed.jsonValue,
        'closedAt': now,
        'saleId': saleId,
        'updatedAt': now,
      },
      where: "id = ? AND status = 'open'",
      whereArgs: [orderId],
    );
    if (count == 0) {
      throw StateError('Open order not found or already closed');
    }
  }

  @override
  Future<void> cancelOrder(String orderId) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.transaction((txn) async {
      await txn.update(
        'OpenOrder',
        {
          'status': OpenOrderStatus.cancelled.jsonValue,
          'closedAt': now,
          'updatedAt': now,
        },
        where: "id = ? AND status = 'open'",
        whereArgs: [orderId],
      );
      await txn.delete('OpenOrderItem', where: 'orderId = ?', whereArgs: [orderId]);
    });
  }

  @override
  Future<OpenOrderModel> transferOrder({
    required String orderId,
    required String newTableName,
    String? newTableId,
  }) async {
    final normalized = newTableName.trim();
    if (normalized.isEmpty) {
      throw StateError('Table name is required');
    }
    final order = await getOpenOrder(orderId);
    if (order == null || order.status != OpenOrderStatus.open) {
      throw StateError('Open order not found');
    }
    if (order.tableName == normalized) {
      return order;
    }
    final occupied = await findOpenByTable(userId: order.userId, tableName: normalized);
    if (occupied != null) {
      throw StateError('Table $normalized is already open');
    }
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.update(
      'OpenOrder',
      {
        'tableName': normalized,
        'tableId': newTableId,
        'updatedAt': now,
      },
      where: "id = ? AND status = 'open'",
      whereArgs: [orderId],
    );
    final updated = await getOpenOrder(orderId);
    if (updated == null) {
      throw StateError('Open order not found after transfer');
    }
    return updated;
  }

  @override
  Future<void> markItemsSentToKitchen(List<String> itemIds) async {
    if (itemIds.isEmpty) {
      return;
    }
    final now = DateTime.now().toUtc().toIso8601String();
    final batch = _database.batch();
    for (final id in itemIds) {
      batch.update(
        'OpenOrderItem',
        {
          'kitchenStatus': KitchenItemStatus.sent.jsonValue,
          'sentToKitchenAt': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<OpenOrderItemModel>> _itemsFor(String orderId) async {
    final rows = await _database.query(
      'OpenOrderItem',
      where: 'orderId = ?',
      whereArgs: [orderId],
      orderBy: 'sortIndex ASC, addedAt ASC',
    );
    return rows.map(OpenOrderItemModel.fromDatabase).toList(growable: false);
  }
}
