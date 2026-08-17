import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/services/menu/menu_localized_text.dart';
import '../../../domain/entities/product_entity.dart';
import '../locale/locale_notifier.dart';

class SettlementProductsState extends Equatable {
  final bool isLoading;
  final String? errorMessage;
  final List<ProductEntity> products;
  final String query;

  const SettlementProductsState({
    this.isLoading = false,
    this.errorMessage,
    this.products = const [],
    this.query = '',
  });

  List<ProductEntity> get visibleProducts {
    if (query.trim().isEmpty) {
      return products;
    }
    final needle = query.trim().toLowerCase();
    return products
        .where(
          (product) =>
              MenuLocalizedText.searchBlob(product.name).contains(needle) ||
              product.id.toLowerCase().contains(needle) ||
              (product.supplierName ?? '').toLowerCase().contains(needle),
        )
        .toList(growable: false);
  }

  SettlementProductsState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    List<ProductEntity>? products,
    String? query,
  }) {
    return SettlementProductsState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      products: products ?? this.products,
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [isLoading, errorMessage, products, query];
}

final settlementProductsNotifierProvider =
    AutoDisposeNotifierProvider<SettlementProductsNotifier, SettlementProductsState>(
  SettlementProductsNotifier.new,
);

class SettlementProductsNotifier extends AutoDisposeNotifier<SettlementProductsState> {
  @override
  SettlementProductsState build() {
    Future.microtask(load);
    return const SettlementProductsState(isLoading: true);
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await ref.read(menuRepositoryProvider).loadCachedMenu();
    if (result.isFailure) {
      state = state.copyWith(isLoading: false, errorMessage: result.error);
      return;
    }
    final menu = result.data;
    if (menu == null) {
      state = state.copyWith(
        isLoading: false,
        products: const [],
        errorMessage: ref.read(appStringsProvider).noLocalMenuSyncFirst,
      );
      return;
    }
    state = state.copyWith(
      isLoading: false,
      products: menu.products,
      clearError: true,
    );
  }

  void search(String query) {
    state = state.copyWith(query: query);
  }

  Future<bool> save({
    required String productId,
    required bool requiresSettlement,
    required String supplierName,
    required double supplierCost,
  }) async {
    final result = await ref.read(menuRepositoryProvider).setSettlementOverride(
          productId: productId,
          requiresSettlement: requiresSettlement,
          supplierName: supplierName,
          supplierCost: supplierCost,
        );
    if (result.isFailure) {
      state = state.copyWith(errorMessage: result.error);
      return false;
    }
    state = state.copyWith(products: result.data!.products, clearError: true);
    return true;
  }
}
