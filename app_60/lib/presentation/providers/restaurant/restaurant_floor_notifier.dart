import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../domain/entities/cart_item_entity.dart';
import '../../../domain/entities/open_order_entity.dart';
import '../../../domain/entities/product_entity.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../../domain/usecases/params/create_sale_params.dart';
import '../../../domain/usecases/sales_usecases.dart';
import '../auth/auth_notifier.dart';
import '../sync/sync_notifier.dart';
import '../transactions/transactions_notifier.dart';
import '../locale/locale_notifier.dart';
import 'restaurant_floor_state.dart';

final restaurantFloorProvider =
    AutoDisposeNotifierProvider<RestaurantFloorNotifier, RestaurantFloorState>(
  RestaurantFloorNotifier.new,
);

class RestaurantFloorNotifier extends AutoDisposeNotifier<RestaurantFloorState> {
  @override
  RestaurantFloorState build() {
    Future.microtask(load);
    return const RestaurantFloorState(isLoading: true);
  }

  void setTab(RestaurantWorkspaceTab tab) {
    unawaited(_setTab(tab));
  }

  Future<void> _setTab(RestaurantWorkspaceTab tab) async {
    await _releaseEmptySeat();
    await load();
    state = state.copyWith(
      tab: tab,
      clearError: true,
      clearDraft: tab != RestaurantWorkspaceTab.menu,
    );
  }

  Future<void> load({bool quiet = false}) async {
    final session = ref.read(authNotifierProvider).session;
    if (session == null) {
      state = RestaurantFloorState(error: ref.read(appStringsProvider).pleaseSignIn);
      return;
    }
    final previousTab = state.tab;
    final previousActive = state.activeOrderId;
    final previousStaging = state.stagingItems;
    final previousDraftName = state.draftTableName;
    final previousDraftId = state.draftTableId;
    // Quiet reload must not flip isLoading — that unmounts the menu pane.
    state = quiet
        ? state.copyWith(clearError: true)
        : state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(restaurantRepositoryProvider);
      final tables = await repo.ensureDefaultTables(session.user.id);
      var openOrders = await repo.listOpenOrders(session.user.id);

      // Empty open seats → release to idle (skip when quiet: add-item races).
      if (!quiet) {
        final empties = openOrders.where((o) => o.items.isEmpty).toList(growable: false);
        for (final empty in empties) {
          await repo.cancelOrder(empty.id);
        }
        if (empties.isNotEmpty) {
          openOrders = await repo.listOpenOrders(session.user.id);
        }
      }

      final stillOpen = previousActive != null &&
          openOrders.any((order) => order.id == previousActive && order.items.isNotEmpty);
      // Sold-quantity scan is expensive on P9 — only on full (non-quiet) loads.
      Map<String, double> sold = state.soldByProductId;
      if (!quiet) {
        try {
          sold = await ref.read(salesRepositoryProvider).productSoldQuantities();
        } catch (_) {
          // Keep previous sold map if query fails.
        }
      }
      state = state.copyWith(
        isLoading: false,
        tables: tables,
        openOrders: openOrders,
        clearError: true,
        tab: previousTab,
        stagingItems: previousStaging,
        activeOrderId: stillOpen ? previousActive : null,
        clearActiveOrder: !stillOpen,
        soldByProductId: sold,
        draftTableName: previousDraftName,
        draftTableId: previousDraftId,
      );
    } catch (error) {
      state = state.copyWith(isLoading: false, error: error.toString());
    }
  }

  /// Open idle table (or enter occupied). Flushes staging cart into the open order.
  /// Selecting a table with no dishes does not occupy it until the first item is added.
  Future<OpenOrderEntity?> openOrEnterTable({
    required String tableName,
    String? tableId,
    RestaurantWorkspaceTab? afterTab,
  }) async {
    final session = ref.read(authNotifierProvider).session;
    if (session == null) {
      state = state.copyWith(error: ref.read(appStringsProvider).pleaseSignIn);
      return null;
    }
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _releaseEmptySeat();
      final repo = ref.read(restaurantRepositoryProvider);
      final normalized = tableName.trim();
      final existing = state.openByTable[normalized];
      if (existing != null) {
        await load();
        state = state.copyWith(
          isBusy: false,
          activeOrderId: existing.id,
          clearDraft: true,
          tab: afterTab ?? RestaurantWorkspaceTab.menu,
        );
        return state.activeOrder ?? existing;
      }

      // Stale empty open row (not in openByTable filter) — cancel if present.
      final rawOpen = (await repo.listOpenOrders(session.user.id))
          .where((o) => o.tableName == normalized)
          .toList(growable: false);
      for (final stale in rawOpen) {
        if (stale.items.isEmpty) {
          await repo.cancelOrder(stale.id);
        }
      }

      final staging = List<CartItemEntity>.from(state.stagingItems);
      if (staging.isEmpty) {
        state = state.copyWith(
          isBusy: false,
          clearActiveOrder: true,
          draftTableName: normalized,
          draftTableId: tableId,
          tab: afterTab ?? RestaurantWorkspaceTab.menu,
          clearError: true,
        );
        return null;
      }

      final order = await repo.openTable(
        userId: session.user.id,
        deviceId: session.device.id,
        tableName: normalized,
        tableId: tableId,
      );
      for (final line in staging) {
        await repo.addItem(
          orderId: order.id,
          product: line.product,
          quantity: line.quantity,
        );
      }

      await load();
      state = state.copyWith(
        isBusy: false,
        activeOrderId: order.id,
        clearStaging: true,
        clearDraft: true,
        tab: afterTab ?? RestaurantWorkspaceTab.menu,
      );
      return state.activeOrder ?? order;
    } catch (error) {
      state = state.copyWith(isBusy: false, error: error.toString());
      return null;
    }
  }

  void setActiveOrder(String? orderId, {RestaurantWorkspaceTab? tab}) {
    unawaited(() async {
      await _releaseEmptySeat();
      await load();
      if (orderId == null) {
        state = state.copyWith(
          clearActiveOrder: true,
          clearDraft: true,
          tab: tab ?? state.tab,
        );
      } else {
        state = state.copyWith(
          activeOrderId: orderId,
          clearDraft: true,
          tab: tab ?? RestaurantWorkspaceTab.menu,
          clearError: true,
        );
      }
    }());
  }

  /// Add to active table if set; else open draft table on first dish; else staging.
  Future<void> addProduct(ProductEntity product, {double quantity = 1}) async {
    final orderId = state.activeOrderId;
    if (orderId != null) {
      state = state.copyWith(isBusy: true, clearError: true);
      try {
        await ref.read(restaurantRepositoryProvider).addItem(
              orderId: orderId,
              product: product,
              quantity: quantity,
            );
        // Patch only this order — full load + sold scan freezes P9 on every tap.
        await _patchOpenOrder(orderId);
      } catch (error) {
        state = state.copyWith(isBusy: false, error: error.toString());
      }
      return;
    }

    final draftName = state.draftTableName?.trim();
    if (draftName != null && draftName.isNotEmpty) {
      final session = ref.read(authNotifierProvider).session;
      if (session == null) {
        state = state.copyWith(error: ref.read(appStringsProvider).pleaseSignIn);
        return;
      }
      state = state.copyWith(isBusy: true, clearError: true);
      try {
        final repo = ref.read(restaurantRepositoryProvider);
        final order = await repo.openTable(
          userId: session.user.id,
          deviceId: session.device.id,
          tableName: draftName,
          tableId: state.draftTableId,
        );
        await repo.addItem(
          orderId: order.id,
          product: product,
          quantity: quantity,
        );
        state = state.copyWith(
          activeOrderId: order.id,
          clearDraft: true,
          tab: RestaurantWorkspaceTab.menu,
        );
        await _patchOpenOrder(order.id);
      } catch (error) {
        state = state.copyWith(isBusy: false, error: error.toString());
      }
      return;
    }

    _addToStaging(product, quantity: quantity);
  }

  Future<void> _releaseEmptySeat() async {
    final id = state.activeOrderId;
    if (id == null) {
      return;
    }
    OpenOrderEntity? order;
    for (final candidate in state.openOrders) {
      if (candidate.id == id) {
        order = candidate;
        break;
      }
    }
    if (order == null || order.items.isNotEmpty) {
      return;
    }
    try {
      await ref.read(restaurantRepositoryProvider).cancelOrder(id);
    } catch (_) {
      // Best-effort release.
    }
  }

  void _addToStaging(ProductEntity product, {double quantity = 1}) {
    final items = List<CartItemEntity>.from(state.stagingItems);
    final index = items.indexWhere((item) => item.product.id == product.id);
    if (index >= 0) {
      items[index] = items[index].copyWith(quantity: items[index].quantity + quantity);
    } else {
      items.add(CartItemEntity(product: product, quantity: quantity));
    }
    state = state.copyWith(stagingItems: items, clearError: true);
  }

  void setStagingQuantity(String productId, double quantity) {
    final items = List<CartItemEntity>.from(state.stagingItems);
    final index = items.indexWhere((item) => item.product.id == productId);
    if (index < 0) {
      return;
    }
    if (quantity <= 0) {
      items.removeAt(index);
    } else {
      items[index] = items[index].copyWith(quantity: quantity);
    }
    state = state.copyWith(stagingItems: items);
  }

  void clearStaging() {
    state = state.copyWith(clearStaging: true);
  }

  Future<bool> addTable(String name) async {
    final session = ref.read(authNotifierProvider).session;
    if (session == null) {
      state = state.copyWith(error: ref.read(appStringsProvider).pleaseSignIn);
      return false;
    }
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await ref.read(restaurantRepositoryProvider).addTable(
            userId: session.user.id,
            name: name,
          );
      await load();
      state = state.copyWith(isBusy: false);
      return true;
    } catch (error) {
      state = state.copyWith(isBusy: false, error: error.toString());
      return false;
    }
  }

  Future<bool> renameTable({
    required String tableId,
    required String newName,
  }) async {
    final session = ref.read(authNotifierProvider).session;
    if (session == null) {
      state = state.copyWith(error: ref.read(appStringsProvider).pleaseSignIn);
      return false;
    }
    final previousActive = state.activeOrderId;
    final tab = state.tab;
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await ref.read(restaurantRepositoryProvider).renameTable(
            userId: session.user.id,
            tableId: tableId,
            newName: newName,
          );
      await load();
      state = state.copyWith(
        isBusy: false,
        tab: tab,
        activeOrderId: previousActive,
        clearActiveOrder: previousActive == null,
      );
      return true;
    } catch (error) {
      state = state.copyWith(isBusy: false, error: error.toString());
      return false;
    }
  }

  Future<void> setQuantity(String itemId, double quantity) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await ref.read(restaurantRepositoryProvider).setItemQuantity(
            itemId: itemId,
            quantity: quantity,
          );
      await _reloadActive();
    } catch (error) {
      state = state.copyWith(isBusy: false, error: error.toString());
    }
  }

  Future<void> removeItem(String itemId) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await ref.read(restaurantRepositoryProvider).removeItem(itemId);
      await _reloadActive();
    } catch (error) {
      state = state.copyWith(isBusy: false, error: error.toString());
    }
  }

  Future<bool> transferActiveOrder({
    required String newTableName,
    String? newTableId,
  }) async {
    final order = state.activeOrder;
    if (order == null) {
      state = state.copyWith(error: ref.read(appStringsProvider).noActiveTable);
      return false;
    }
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final updated = await ref.read(restaurantRepositoryProvider).transferOrder(
            orderId: order.id,
            newTableName: newTableName,
            newTableId: newTableId,
          );
      await load();
      state = state.copyWith(
        isBusy: false,
        activeOrderId: updated.id,
        tab: RestaurantWorkspaceTab.menu,
      );
      return true;
    } catch (error) {
      state = state.copyWith(isBusy: false, error: error.toString());
      return false;
    }
  }

  /// Send pending kitchen lines to the kitchen printer.
  /// No kitchen printer configured → soft error, keep pending (button is hidden in UI).
  Future<bool> sendToKitchen() async {
    final order = state.activeOrder;
    if (order == null) {
      state = state.copyWith(error: ref.read(appStringsProvider).noActiveTable);
      return false;
    }
    final pending = order.pendingKitchenItems;
    if (pending.isEmpty) {
      return true;
    }
    final printerRepo = ref.read(printerRepositoryProvider);
    if (printerRepo.kitchenPrinter == null) {
      state = state.copyWith(
        error: ref.read(appStringsProvider).kitchenPrinterRequired,
      );
      return false;
    }
    if (state.isSendingKitchen) {
      return false;
    }
    state = state.copyWith(isSendingKitchen: true, clearError: true);
    try {
      final result = await printerRepo.printKitchenTicket(
        tableName: order.tableName,
        items: [
          for (final item in pending)
            (
              name: item.productName,
              quantity: item.quantity,
              note: item.note,
            ),
        ],
      );
      if (result.isFailure) {
        state = state.copyWith(
          error: ref.read(appStringsProvider).kitchenPrintFailed(result.error ?? ''),
        );
        return false;
      }
      await ref.read(restaurantRepositoryProvider).markItemsSentToKitchen(
            pending.map((item) => item.id).toList(growable: false),
          );
      // Leave the table context after kitchen send so the next picks go to
      // staging / a new table, not silently onto the same open order.
      await load(quiet: true);
      state = state.copyWith(
        tab: RestaurantWorkspaceTab.menu,
        clearActiveOrder: true,
        clearDraft: true,
        clearStaging: true,
      );
      return true;
    } catch (error) {
      state = state.copyWith(error: error.toString());
      return false;
    } finally {
      state = state.copyWith(isSendingKitchen: false);
    }
  }

  Future<bool> closeActiveOrder({
    required DiscountType discountType,
    required double discountValue,
    required PaymentMethod paymentMethod,
    required double receivedAmount,
    String? vipNumber,
    String? note,
  }) async {
    final order = state.activeOrder;
    if (order == null || order.items.isEmpty) {
      state = state.copyWith(error: ref.read(appStringsProvider).noItemsOnTable);
      return false;
    }
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final cartItems = [
        for (final item in order.items)
          CartItemEntity(
            product: productSnapshotFromOpenItem(item),
            quantity: item.quantity,
          ),
      ];
      final result = await CreateSaleUsecase(ref.read(salesRepositoryProvider)).call(
        CreateSaleParams(
          items: cartItems,
          discountType: discountType,
          discountValue: discountValue,
          paymentMethod: paymentMethod,
          receivedAmount: receivedAmount,
          vipNumber: vipNumber,
          note: [
            if (note != null && note.trim().isNotEmpty) note.trim(),
            // Stable English marker so transaction lists parse the table in any UI locale.
            'Table ${order.tableName}',
          ].where((part) => part.isNotEmpty).join(' · '),
        ),
      );
      if (result.isFailure) {
        state = state.copyWith(isBusy: false, error: result.error);
        return false;
      }
      final sale = result.data!;
      await ref.read(restaurantRepositoryProvider).closeOrder(
            orderId: order.id,
            saleId: sale.id,
          );
      ref.invalidate(transactionsNotifierProvider);
      unawaited(ref.read(syncNotifierProvider.notifier).maybeSyncAfterLocalWrite());
      unawaited(_printFrontReceipt(sale));
      state = state.copyWith(
        isBusy: false,
        clearActiveOrder: true,
        tab: RestaurantWorkspaceTab.menu,
        clearStaging: true,
      );
      await load();
      return true;
    } catch (error) {
      state = state.copyWith(isBusy: false, error: error.toString());
      return false;
    }
  }

  Future<void> _printFrontReceipt(SaleEntity sale) async {
    try {
      final printerRepository = ref.read(printerRepositoryProvider);
      // Honor "no front printer" — do not auto-assign built-in just to print.
      if (printerRepository.frontPrinter == null) {
        return;
      }
      await printerRepository.printSale(sale);
    } catch (_) {
      // Print must not block settle.
    }
  }

  Future<void> cancelActiveOrder() async {
    final orderId = state.activeOrderId;
    if (orderId == null) {
      return;
    }
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await ref.read(restaurantRepositoryProvider).cancelOrder(orderId);
      state = state.copyWith(
        isBusy: false,
        clearActiveOrder: true,
        tab: RestaurantWorkspaceTab.menu,
      );
      await load();
    } catch (error) {
      state = state.copyWith(isBusy: false, error: error.toString());
    }
  }

  Future<void> _reloadActive() async {
    final orderId = state.activeOrderId;
    if (orderId == null) {
      state = state.copyWith(isBusy: false);
      return;
    }
    await _patchOpenOrder(orderId);
  }

  /// Refresh a single open order in memory (no full table/sold scan).
  Future<void> _patchOpenOrder(String orderId) async {
    final tab = state.tab;
    final staging = state.stagingItems;
    try {
      final fresh =
          await ref.read(restaurantRepositoryProvider).getOpenOrder(orderId);
      final orders = List<OpenOrderEntity>.from(state.openOrders);
      final idx = orders.indexWhere((o) => o.id == orderId);
      final stillOpen = fresh != null &&
          fresh.status == OpenOrderStatus.open &&
          fresh.items.isNotEmpty;
      if (!stillOpen) {
        if (idx >= 0) {
          orders.removeAt(idx);
        }
        state = state.copyWith(
          isBusy: false,
          openOrders: orders,
          tab: RestaurantWorkspaceTab.menu,
          stagingItems: staging,
          clearActiveOrder: true,
          clearDraft: true,
        );
        return;
      }
      if (idx >= 0) {
        orders[idx] = fresh;
      } else {
        orders.add(fresh);
      }
      state = state.copyWith(
        isBusy: false,
        openOrders: orders,
        tab: tab,
        stagingItems: staging,
        activeOrderId: orderId,
        clearDraft: true,
        clearError: true,
      );
    } catch (error) {
      state = state.copyWith(isBusy: false, error: error.toString());
    }
  }
}