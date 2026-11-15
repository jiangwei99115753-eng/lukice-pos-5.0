import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../domain/entities/cart_item_entity.dart';
import '../../../domain/entities/product_entity.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../../domain/repositories/printer_repository.dart';
import '../../../domain/usecases/params/create_sale_params.dart';
import '../../../domain/usecases/printer_usecases.dart';
import '../../../domain/usecases/sales_usecases.dart';
import '../sync/sync_notifier.dart';
import '../transactions/transactions_notifier.dart';
import 'pos_state.dart';

final posNotifierProvider = AutoDisposeNotifierProvider<PosNotifier, PosState>(PosNotifier.new);

class PosNotifier extends AutoDisposeNotifier<PosState> {
  @override
  PosState build() {
    return const PosState();
  }

  void selectGroup(String? groupId) {
    state = state.copyWith(
      selectedGroupId: groupId,
      clearSelectedGroup: groupId == null,
      clearSelectedCategory: true,
    );
  }

  void selectCategory(String? categoryId) {
    state = state.copyWith(
      selectedCategoryId: categoryId,
      clearSelectedCategory: categoryId == null,
    );
  }

  void search(String query) {
    state = state.copyWith(searchQuery: query.trim().toLowerCase());
  }

  void addProduct(
    ProductEntity product, {
    String? techNo,
    String? techName,
    double? commissionAmount,
    String? serviceType,
  }) {
    final existingIndex = state.items.indexWhere(
      (item) =>
          item.product.id == product.id &&
          item.techNo == techNo &&
          item.serviceType == serviceType,
    );
    if (existingIndex < 0) {
      state = state.copyWith(
        items: [
          ...state.items,
          CartItemEntity(
            product: product,
            quantity: 1,
            techNo: techNo,
            techName: techName,
            commissionAmount: commissionAmount,
            serviceType: serviceType,
          ),
        ],
      );
      return;
    }

    _setQuantity(existingIndex, state.items[existingIndex].quantity + 1);
  }

  /// First tap adds to cart; tap again removes the line.
  void toggleProduct(ProductEntity product) {
    final existingIndex = state.items.indexWhere((item) => item.product.id == product.id);
    if (existingIndex < 0) {
      addProduct(product);
      return;
    }

    removeProduct(product.id);
  }

  void increaseQuantity(String productId) {
    final index = state.items.indexWhere((item) => item.product.id == productId);
    if (index >= 0) {
      _setQuantity(index, state.items[index].quantity + 1);
    }
  }

  void decreaseQuantity(String productId) {
    final index = state.items.indexWhere((item) => item.product.id == productId);
    if (index < 0) {
      return;
    }

    final quantity = state.items[index].quantity - 1;
    if (quantity <= 0) {
      removeProduct(productId);
      return;
    }

    _setQuantity(index, quantity);
  }

  void removeProduct(String productId) {
    state = state.copyWith(
      items: state.items.where((item) => item.product.id != productId).toList(growable: false),
    );
  }

  Future<bool> checkout({
    required DiscountType discountType,
    required double discountValue,
    required PaymentMethod paymentMethod,
    required double receivedAmount,
    String? vipNumber,
    String? note,
  }) async {
    state = state.copyWith(isCheckingOut: true, clearError: true);
    final repository = ref.read(salesRepositoryProvider);
    final result = await CreateSaleUsecase(repository).call(
      CreateSaleParams(
        items: state.items,
        discountType: discountType,
        discountValue: discountValue,
        paymentMethod: paymentMethod,
        receivedAmount: receivedAmount,
        vipNumber: vipNumber,
        note: note,
      ),
    );

    if (result.isFailure) {
      state = state.copyWith(isCheckingOut: false, error: result.error);
      return false;
    }

    final sale = result.data!;
    // Clear cart after local save; print in background
    state = state.copyWith(
      items: const [],
      isCheckingOut: false,
      lastOrderNo: sale.orderNo,
      clearError: true,
    );

    // The transactions tab stays mounted in the shell, so it must be told to
    // reload; otherwise the new sale only shows up after a manual pull.
    ref.invalidate(transactionsNotifierProvider);

    unawaited(ref.read(syncNotifierProvider.notifier).maybeSyncAfterLocalWrite());

    final printerRepository = ref.read(printerRepositoryProvider);
    unawaited(_printSaleInBackground(sale, printerRepository));

    return true;
  }

  Future<void> _printSaleInBackground(SaleEntity sale, PrinterRepository printerRepository) async {
    try {
      // No front printer configured → skip (do not force built-in for auto print).
      if (printerRepository.frontPrinter == null && printerRepository.selectedPrinter == null) {
        return;
      }
      await PrintSaleUsecase(printerRepository).call(sale);
    } catch (_) {
      // Print failure does not block POS; test print in Settings
    }
  }

  void _setQuantity(int index, double quantity) {
    final items = [...state.items];
    items[index] = items[index].copyWith(quantity: double.parse(quantity.toStringAsFixed(1)));
    state = state.copyWith(items: items);
  }
}
