import 'package:equatable/equatable.dart';

import 'product_entity.dart';

enum OpenOrderStatus {
  open,
  closed,
  cancelled;

  static OpenOrderStatus fromJson(String? value) {
    return switch ((value ?? '').trim().toLowerCase()) {
      'closed' => OpenOrderStatus.closed,
      'cancelled' => OpenOrderStatus.cancelled,
      _ => OpenOrderStatus.open,
    };
  }

  String get jsonValue {
    return switch (this) {
      OpenOrderStatus.open => 'open',
      OpenOrderStatus.closed => 'closed',
      OpenOrderStatus.cancelled => 'cancelled',
    };
  }
}

enum KitchenItemStatus {
  pending,
  sent;

  static KitchenItemStatus fromJson(String? value) {
    return switch ((value ?? '').trim().toLowerCase()) {
      'sent' => KitchenItemStatus.sent,
      _ => KitchenItemStatus.pending,
    };
  }

  String get jsonValue {
    return switch (this) {
      KitchenItemStatus.pending => 'pending',
      KitchenItemStatus.sent => 'sent',
    };
  }
}

class OpenOrderItemEntity extends Equatable {
  final String id;
  final String orderId;
  final String productId;
  final String productName;
  final double quantity;
  final double unitPrice;
  final double lineTotal;
  final String? note;
  final bool requiresSettlement;
  final String? supplierName;
  final double? supplierCost;
  final DateTime addedAt;
  final int sortIndex;
  final KitchenItemStatus kitchenStatus;
  final DateTime? sentToKitchenAt;

  const OpenOrderItemEntity({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    required this.addedAt,
    this.note,
    this.requiresSettlement = false,
    this.supplierName,
    this.supplierCost,
    this.sortIndex = 0,
    this.kitchenStatus = KitchenItemStatus.pending,
    this.sentToKitchenAt,
  });

  bool get isPendingKitchen => kitchenStatus == KitchenItemStatus.pending;

  @override
  List<Object?> get props => [
        id,
        orderId,
        productId,
        productName,
        quantity,
        unitPrice,
        lineTotal,
        note,
        requiresSettlement,
        supplierName,
        supplierCost,
        addedAt,
        sortIndex,
        kitchenStatus,
        sentToKitchenAt,
      ];
}

class OpenOrderEntity extends Equatable {
  final String id;
  final String userId;
  final String deviceId;
  final String tableName;
  final String? tableId;
  final OpenOrderStatus status;
  final int? guestCount;
  final String? note;
  final DateTime openedAt;
  final DateTime? closedAt;
  final String? saleId;
  final DateTime updatedAt;
  final List<OpenOrderItemEntity> items;

  const OpenOrderEntity({
    required this.id,
    required this.userId,
    required this.deviceId,
    required this.tableName,
    required this.status,
    required this.openedAt,
    required this.updatedAt,
    this.tableId,
    this.guestCount,
    this.note,
    this.closedAt,
    this.saleId,
    this.items = const [],
  });

  double get subtotal =>
      items.fold<double>(0, (sum, item) => sum + item.lineTotal);

  int get itemCount => items.length;

  int get pendingKitchenCount =>
      items.where((item) => item.isPendingKitchen).length;

  List<OpenOrderItemEntity> get pendingKitchenItems =>
      items.where((item) => item.isPendingKitchen).toList(growable: false);

  OpenOrderEntity copyWith({
    OpenOrderStatus? status,
    String? note,
    DateTime? closedAt,
    String? saleId,
    DateTime? updatedAt,
    List<OpenOrderItemEntity>? items,
  }) {
    return OpenOrderEntity(
      id: id,
      userId: userId,
      deviceId: deviceId,
      tableName: tableName,
      tableId: tableId,
      status: status ?? this.status,
      guestCount: guestCount,
      note: note ?? this.note,
      openedAt: openedAt,
      closedAt: closedAt ?? this.closedAt,
      saleId: saleId ?? this.saleId,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        deviceId,
        tableName,
        tableId,
        status,
        guestCount,
        note,
        openedAt,
        closedAt,
        saleId,
        updatedAt,
        items,
      ];
}

class RestaurantTableEntity extends Equatable {
  final String id;
  final String userId;
  final String name;
  final int sortOrder;
  final bool active;

  const RestaurantTableEntity({
    required this.id,
    required this.userId,
    required this.name,
    this.sortOrder = 0,
    this.active = true,
  });

  @override
  List<Object?> get props => [id, userId, name, sortOrder, active];
}

/// Build a cart-compatible product snapshot for CreateSale on close.
ProductEntity productSnapshotFromOpenItem(OpenOrderItemEntity item) {
  return ProductEntity(
    id: item.productId,
    categoryId: '',
    name: item.productName,
    price: item.unitPrice,
    sortOrder: item.sortIndex,
    version: 0,
    updatedAt: item.addedAt,
    note: item.note,
    requiresSettlement: item.requiresSettlement,
    supplierName: item.supplierName,
    supplierCost: item.supplierCost,
  );
}
