import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/services/media/product_image_cache.dart';
import '../../../domain/entities/company_menu_member_entity.dart';
import '../../../domain/entities/menu_snapshot_entity.dart';
import '../auth/auth_notifier.dart';
import '../pos/pos_notifier.dart';
import 'menu_state.dart';

final menuNotifierProvider = AutoDisposeNotifierProvider<MenuNotifier, MenuState>(MenuNotifier.new);

class MenuNotifier extends AutoDisposeNotifier<MenuState> {
  @override
  MenuState build() {
    Future.microtask(_initialize);
    return const MenuState(isLoading: true);
  }

  Future<void> _initialize() async {
    final repository = ref.read(menuRepositoryProvider);
    final cachedResult = await repository.loadCachedMenu();
    if (cachedResult.isSuccess && cachedResult.data != null) {
      state = MenuState(menu: cachedResult.data, isSyncing: true);
    } else {
      state = MenuState(isSyncing: true, error: cachedResult.error);
    }

    await sync();
  }

  Future<void> sync() async {
    state = state.copyWith(isLoading: state.menu == null, isSyncing: true, clearError: true);
    final repository = ref.read(menuRepositoryProvider);
    final result = await repository.syncMenu();

    if (result.isFailure) {
      state = state.copyWith(isLoading: false, isSyncing: false, error: result.error);
      return;
    }

    state = MenuState(menu: result.data);
    final menu = result.data;
    if (menu != null) {
      unawaited(
        ProductImageCache.prefetchUrls(menu.products.map((p) => p.imageUrl)),
      );
    }
  }

  /// Reload from SQLite only (e.g. after clearing local sales) — no Sheet sync.
  Future<void> reloadCached() async {
    final repository = ref.read(menuRepositoryProvider);
    final result = await repository.loadCachedMenu();
    if (result.isFailure) {
      state = state.copyWith(error: result.error);
      return;
    }
    if (result.data != null) {
      state = state.copyWith(menu: result.data, clearError: true);
    }
  }

  Future<void> saveSelectedGroups(
    Set<String> groupIds, {
    String targetUserId = '',
  }) async {
    final current = state.menu;
    final target = targetUserId.trim();
    final editingSelf = target.isEmpty ||
        (ref.read(authNotifierProvider).session?.user.id == target);

    // Optimistic UI only when editing this device's own prefs.
    if (editingSelf && current != null) {
      state = state.copyWith(
        isSavingPreferences: true,
        clearError: true,
        menu: MenuSnapshotEntity(
          version: current.version,
          syncedAt: current.syncedAt,
          groups: current.groups,
          categories: current.categories,
          products: current.products,
          selectedGroupIds: Set<String>.from(groupIds),
          groupSalesQuantities: current.groupSalesQuantities,
        ),
      );
    } else {
      state = state.copyWith(isSavingPreferences: true, clearError: true);
    }

    final repository = ref.read(menuRepositoryProvider);
    final result = await repository.saveSelectedGroups(groupIds, targetUserId: target);

    if (result.isFailure) {
      final cachedResult = await repository.loadCachedMenu();
      state = state.copyWith(
        isSavingPreferences: false,
        menu: cachedResult.data ?? state.menu,
        error: result.error,
      );
      return;
    }

    state = state.copyWith(isSavingPreferences: false, menu: result.data, clearError: true);

    if (!editingSelf) {
      return;
    }

    // POS filters may point at a group that is no longer visible.
    final visibleIds = result.data!.visibleGroups.map((g) => g.id).toSet();
    final pos = ref.read(posNotifierProvider);
    if (pos.selectedGroupId != null && !visibleIds.contains(pos.selectedGroupId)) {
      ref.read(posNotifierProvider.notifier).selectGroup(null);
    }
  }

  Future<List<CompanyMenuMemberEntity>> listCompanyMembers() async {
    final result = await ref.read(menuRepositoryProvider).listCompanyMembers();
    if (result.isFailure) {
      state = state.copyWith(error: result.error);
      return const [];
    }
    return result.data ?? const [];
  }

  Future<bool> setCustomPrice({
    required String productId,
    required double? price,
  }) async {
    state = state.copyWith(isSavingPrice: true, clearError: true);
    final repository = ref.read(menuRepositoryProvider);
    final result = await repository.setCustomPrice(
      productId: productId,
      price: price,
    );

    if (result.isFailure) {
      state = state.copyWith(isSavingPrice: false, error: result.error);
      return false;
    }

    state = state.copyWith(isSavingPrice: false, menu: result.data, clearError: true);
    return true;
  }

  Future<bool> setStoppedSale({
    required String productId,
    required bool stopped,
  }) async {
    state = state.copyWith(isSavingPrice: true, clearError: true);
    final repository = ref.read(menuRepositoryProvider);
    final result = await repository.setStoppedSale(
      productId: productId,
      stopped: stopped,
    );

    if (result.isFailure) {
      state = state.copyWith(isSavingPrice: false, error: result.error);
      return false;
    }

    state = state.copyWith(isSavingPrice: false, menu: result.data, clearError: true);
    return true;
  }
}
