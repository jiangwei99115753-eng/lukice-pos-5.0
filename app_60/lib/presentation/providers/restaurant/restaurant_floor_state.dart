import 'package:equatable/equatable.dart';

import '../../../domain/entities/cart_item_entity.dart';
import '../../../domain/entities/open_order_entity.dart';

enum RestaurantWorkspaceTab {
  menu,
  idleTables,
  busyTables,
  checkout,
}

class RestaurantFloorState extends Equatable {
  final bool isLoading;
  final bool isBusy;
  /// Kitchen send in progress — only disables 送厨, not the whole floor.
  final bool isSendingKitchen;
  final List<RestaurantTableEntity> tables;
  final List<OpenOrderEntity> openOrders;
  final String? error;
  final String? activeOrderId;
  final RestaurantWorkspaceTab tab;
  final List<CartItemEntity> stagingItems;
  final Map<String, double> soldByProductId;

  /// Selected idle table waiting for first dish (no OpenOrder yet).
  final String? draftTableName;
  final String? draftTableId;

  const RestaurantFloorState({
    this.isLoading = false,
    this.isBusy = false,
    this.isSendingKitchen = false,
    this.tables = const [],
    this.openOrders = const [],
    this.error,
    this.activeOrderId,
    this.tab = RestaurantWorkspaceTab.menu,
    this.stagingItems = const [],
    this.soldByProductId = const {},
    this.draftTableName,
    this.draftTableId,
  });

  /// Only orders that have at least one item count as occupying a table.
  Map<String, OpenOrderEntity> get openByTable {
    return {
      for (final order in openOrders)
        if (order.items.isNotEmpty) order.tableName: order,
    };
  }

  OpenOrderEntity? get activeOrder {
    if (activeOrderId == null) {
      return null;
    }
    for (final order in openOrders) {
      if (order.id == activeOrderId) {
        return order;
      }
    }
    return null;
  }

  bool get hasDraftTable =>
      draftTableName != null && draftTableName!.trim().isNotEmpty;

  List<RestaurantTableEntity> get idleTables {
    return tables.where((t) => openByTable[t.name] == null).toList(growable: false);
  }

  List<RestaurantTableEntity> get busyTables {
    return tables.where((t) => openByTable[t.name] != null).toList(growable: false);
  }

  double get stagingSubtotal =>
      stagingItems.fold<double>(0, (sum, item) => sum + item.total);

  RestaurantFloorState copyWith({
    bool? isLoading,
    bool? isBusy,
    bool? isSendingKitchen,
    List<RestaurantTableEntity>? tables,
    List<OpenOrderEntity>? openOrders,
    String? error,
    bool clearError = false,
    String? activeOrderId,
    bool clearActiveOrder = false,
    RestaurantWorkspaceTab? tab,
    List<CartItemEntity>? stagingItems,
    bool clearStaging = false,
    Map<String, double>? soldByProductId,
    String? draftTableName,
    String? draftTableId,
    bool clearDraft = false,
  }) {
    return RestaurantFloorState(
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      isSendingKitchen: isSendingKitchen ?? this.isSendingKitchen,
      tables: tables ?? this.tables,
      openOrders: openOrders ?? this.openOrders,
      error: clearError ? null : error ?? this.error,
      activeOrderId: clearActiveOrder ? null : activeOrderId ?? this.activeOrderId,
      tab: tab ?? this.tab,
      stagingItems: clearStaging ? const [] : stagingItems ?? this.stagingItems,
      soldByProductId: soldByProductId ?? this.soldByProductId,
      draftTableName: clearDraft ? null : draftTableName ?? this.draftTableName,
      draftTableId: clearDraft ? null : draftTableId ?? this.draftTableId,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isBusy,
        isSendingKitchen,
        tables,
        openOrders,
        error,
        activeOrderId,
        tab,
        stagingItems,
        soldByProductId,
        draftTableName,
        draftTableId,
      ];
}
