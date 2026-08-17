import '../../domain/entities/open_order_entity.dart';

class OpenOrderItemModel extends OpenOrderItemEntity {
  const OpenOrderItemModel({
    required super.id,
    required super.orderId,
    required super.productId,
    required super.productName,
    required super.quantity,
    required super.unitPrice,
    required super.lineTotal,
    required super.addedAt,
    super.note,
    super.requiresSettlement = false,
    super.supplierName,
    super.supplierCost,
    super.sortIndex = 0,
    super.kitchenStatus = KitchenItemStatus.pending,
    super.sentToKitchenAt,
  });

  factory OpenOrderItemModel.fromDatabase(Map<String, Object?> row) {
    return OpenOrderItemModel(
      id: row['id'] as String,
      orderId: row['orderId'] as String,
      productId: row['productId'] as String,
      productName: row['productName'] as String,
      quantity: (row['quantity'] as num).toDouble(),
      unitPrice: (row['unitPrice'] as num).toDouble(),
      lineTotal: (row['lineTotal'] as num).toDouble(),
      note: row['note'] as String?,
      requiresSettlement: (row['requiresSettlement'] as int? ?? 0) == 1,
      supplierName: (row['supplierName'] as String?)?.trim().isEmpty == true
          ? null
          : row['supplierName'] as String?,
      supplierCost: row['supplierCost'] == null
          ? null
          : (row['supplierCost'] as num).toDouble(),
      addedAt: DateTime.parse(row['addedAt'] as String).toUtc(),
      sortIndex: row['sortIndex'] as int? ?? 0,
      kitchenStatus: KitchenItemStatus.fromJson(row['kitchenStatus'] as String?),
      sentToKitchenAt: row['sentToKitchenAt'] == null
          ? null
          : DateTime.parse(row['sentToKitchenAt'] as String).toUtc(),
    );
  }

  Map<String, Object?> toDatabase() {
    return {
      'id': id,
      'orderId': orderId,
      'productId': productId,
      'productName': productName,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'lineTotal': lineTotal,
      'note': note,
      'requiresSettlement': requiresSettlement ? 1 : 0,
      'supplierName': supplierName ?? '',
      'supplierCost': supplierCost ?? 0,
      'addedAt': addedAt.toUtc().toIso8601String(),
      'sortIndex': sortIndex,
      'kitchenStatus': kitchenStatus.jsonValue,
      'sentToKitchenAt': sentToKitchenAt?.toUtc().toIso8601String(),
    };
  }
}

class OpenOrderModel extends OpenOrderEntity {
  const OpenOrderModel({
    required super.id,
    required super.userId,
    required super.deviceId,
    required super.tableName,
    required super.status,
    required super.openedAt,
    required super.updatedAt,
    super.tableId,
    super.guestCount,
    super.note,
    super.closedAt,
    super.saleId,
    super.items = const [],
  });

  factory OpenOrderModel.fromDatabase(
    Map<String, Object?> row, {
    List<OpenOrderItemModel> items = const [],
  }) {
    return OpenOrderModel(
      id: row['id'] as String,
      userId: row['userId'] as String,
      deviceId: row['deviceId'] as String,
      tableName: row['tableName'] as String,
      tableId: row['tableId'] as String?,
      status: OpenOrderStatus.fromJson(row['status'] as String?),
      guestCount: row['guestCount'] as int?,
      note: row['note'] as String?,
      openedAt: DateTime.parse(row['openedAt'] as String).toUtc(),
      closedAt: row['closedAt'] == null
          ? null
          : DateTime.parse(row['closedAt'] as String).toUtc(),
      saleId: row['saleId'] as String?,
      updatedAt: DateTime.parse(row['updatedAt'] as String).toUtc(),
      items: items,
    );
  }

  Map<String, Object?> toDatabase() {
    return {
      'id': id,
      'userId': userId,
      'deviceId': deviceId,
      'tableName': tableName,
      'tableId': tableId,
      'status': status.jsonValue,
      'guestCount': guestCount,
      'note': note,
      'openedAt': openedAt.toUtc().toIso8601String(),
      'closedAt': closedAt?.toUtc().toIso8601String(),
      'saleId': saleId,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }
}

class RestaurantTableModel extends RestaurantTableEntity {
  const RestaurantTableModel({
    required super.id,
    required super.userId,
    required super.name,
    super.sortOrder = 0,
    super.active = true,
  });

  factory RestaurantTableModel.fromDatabase(Map<String, Object?> row) {
    return RestaurantTableModel(
      id: row['id'] as String,
      userId: row['userId'] as String,
      name: row['name'] as String,
      sortOrder: row['sortOrder'] as int? ?? 0,
      active: (row['active'] as int? ?? 1) == 1,
    );
  }

  Map<String, Object?> toDatabase() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'sortOrder': sortOrder,
      'active': active ? 1 : 0,
    };
  }
}
