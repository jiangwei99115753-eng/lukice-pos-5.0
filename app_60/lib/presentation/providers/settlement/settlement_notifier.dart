import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../domain/entities/settlement_entity.dart';
import '../../../data/repositories/settlement_repository_impl.dart';
import '../expenses/expenses_notifier.dart';
import '../menu/menu_notifier.dart';
import '../sync/sync_notifier.dart';
import '../locale/locale_notifier.dart';

class SettlementState extends Equatable {
  final bool isLoading;
  final bool isRefreshing;
  final bool isSaving;
  final String? errorMessage;
  final List<OpenSettlementItemEntity> items;
  final Set<String> selectedIds;
  final Map<String, double> unitCosts;
  /// True after a successful server refresh merge in this session.
  final bool fromServer;

  const SettlementState({
    this.isLoading = false,
    this.isRefreshing = false,
    this.isSaving = false,
    this.errorMessage,
    this.items = const [],
    this.selectedIds = const {},
    this.unitCosts = const {},
    this.fromServer = false,
  });

  SettlementState copyWith({
    bool? isLoading,
    bool? isRefreshing,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    List<OpenSettlementItemEntity>? items,
    Set<String>? selectedIds,
    Map<String, double>? unitCosts,
    bool? fromServer,
  }) {
    return SettlementState(
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      items: items ?? this.items,
      selectedIds: selectedIds ?? this.selectedIds,
      unitCosts: unitCosts ?? this.unitCosts,
      fromServer: fromServer ?? this.fromServer,
    );
  }

  double get selectedTotal {
    var sum = 0.0;
    for (final item in items) {
      if (!selectedIds.contains(item.id)) {
        continue;
      }
      final unit = unitCosts[item.id] ?? item.defaultCost;
      sum += item.remainQty * unit;
    }
    return sum;
  }

  @override
  List<Object?> get props => [
        isLoading,
        isRefreshing,
        isSaving,
        errorMessage,
        items,
        selectedIds,
        unitCosts,
        fromServer,
      ];
}

final settlementNotifierProvider =
    AutoDisposeNotifierProvider<SettlementNotifier, SettlementState>(
        SettlementNotifier.new);

class SettlementNotifier extends AutoDisposeNotifier<SettlementState> {
  /// Process-wide: limit how often settlement hits the server.
  static DateTime? _lastServerRefreshAt;
  static const Duration serverRefreshMinInterval = Duration(seconds: 60);

  SettlementRepositoryImpl get _repo => ref.read(settlementRepositoryProvider);

  @override
  SettlementState build() => const SettlementState();

  /// Open screen / after local writes: local sales cache only.
  Future<void> load({String? fromDate, String? toDate}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await _repo.listOpen(fromDate: fromDate, toDate: toDate);
    if (result.isSuccess) {
      final data = result.data ?? const <OpenSettlementItemEntity>[];
      final costs = <String, double>{
        for (final item in data) item.id: item.defaultCost,
      };
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        items: data,
        selectedIds: {},
        unitCosts: costs,
        fromServer: false,
        clearError: true,
      );
      return;
    }
    state = state.copyWith(
      isLoading: false,
      isRefreshing: false,
      errorMessage: result.error ?? ref.read(appStringsProvider).loadFailed,
    );
  }

  /// Manual cloud refresh (rate-limited). Merges company open obligations.
  Future<void> refreshFromServer({String? fromDate, String? toDate}) async {
    final s = ref.read(appStringsProvider);
    final last = _lastServerRefreshAt;
    if (last != null) {
      final wait = serverRefreshMinInterval - DateTime.now().difference(last);
      if (wait > Duration.zero) {
        final secs = wait.inSeconds + 1;
        state = state.copyWith(errorMessage: s.settlementRefreshWait(secs));
        return;
      }
    }
    if (state.isRefreshing || state.isLoading) {
      return;
    }
    state = state.copyWith(isRefreshing: true, clearError: true);
    // Count the attempt even if it fails, so spam-taps cannot flood GAS.
    _lastServerRefreshAt = DateTime.now();
    final result = await _repo.refreshOpenFromServer(
      fromDate: fromDate,
      toDate: toDate,
    );
    if (result.isSuccess) {
      final data = result.data ?? const <OpenSettlementItemEntity>[];
      final costs = <String, double>{
        for (final item in data) item.id: item.defaultCost,
      };
      state = state.copyWith(
        isRefreshing: false,
        isLoading: false,
        items: data,
        selectedIds: {},
        unitCosts: costs,
        fromServer: true,
        clearError: true,
      );
      return;
    }
    state = state.copyWith(
      isRefreshing: false,
      errorMessage: result.error ?? s.loadFailed,
    );
  }

  void toggle(String id) {
    final next = Set<String>.from(state.selectedIds);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    state = state.copyWith(selectedIds: next);
  }

  void selectAll() {
    state = state.copyWith(selectedIds: state.items.map((e) => e.id).toSet());
  }

  void clearSelection() {
    state = state.copyWith(selectedIds: {});
  }

  void setUnitCost(String id, double cost) {
    final next = Map<String, double>.from(state.unitCosts);
    next[id] = cost < 0 ? 0 : cost;
    state = state.copyWith(unitCosts: next);
  }

  void setUnitCosts(Map<String, double> costs) {
    final next = Map<String, double>.from(state.unitCosts);
    for (final entry in costs.entries) {
      next[entry.key] = entry.value < 0 ? 0 : entry.value;
    }
    state = state.copyWith(unitCosts: next);
  }

  Future<bool> markNoSettlement(OpenSettlementItemEntity item) async {
    final result = await ref.read(menuRepositoryProvider).setSettlementOverride(
          productId: item.productId,
          requiresSettlement: false,
          supplierName: item.supplierName,
          supplierCost: item.defaultCost,
        );
    if (result.isFailure) {
      state = state.copyWith(
        errorMessage: result.error ?? ref.read(appStringsProvider).couldNotMarkProductNotRequired,
      );
      return false;
    }
    ref.invalidate(menuNotifierProvider);
    await load();
    return true;
  }

  Future<bool> confirmSelected({
    required String paymentMethod,
    String? note,
  }) async {
    if (state.selectedIds.isEmpty) {
      state = state.copyWith(errorMessage: ref.read(appStringsProvider).selectAtLeastOneItem);
      return false;
    }
    final selectedItems = state.items
        .where((item) => state.selectedIds.contains(item.id))
        .toList(growable: false);
    for (final item in selectedItems) {
      final unitCost = state.unitCosts[item.id] ?? item.defaultCost;
      if (!unitCost.isFinite || unitCost <= 0) {
        state = state.copyWith(
          errorMessage: ref.read(appStringsProvider).enterPriceGt0(item.productName),
        );
        return false;
      }
    }
    state = state.copyWith(isSaving: true, clearError: true);
    final lines = <SettlementLineDraft>[];
    String? supplier;
    for (final item in state.items) {
      if (!state.selectedIds.contains(item.id)) {
        continue;
      }
      supplier ??= item.supplierName.isEmpty ? null : item.supplierName;
      lines.add(
        SettlementLineDraft(
          obligationId: item.id == item.saleItemId ? '' : item.id,
          saleId: item.saleId,
          saleItemId: item.saleItemId,
          productId: item.productId,
          productName: item.productName,
          supplierName: item.supplierName,
          settleQty: item.remainQty,
          settleUnitPrice: state.unitCosts[item.id] ?? item.defaultCost,
        ),
      );
    }
    final today = DateTime.now();
    final settleDate =
        '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final result = await _repo.settle(
      settleDate: settleDate,
      paymentMethod: paymentMethod,
      supplierName: supplier,
      note: note,
      lines: lines,
    );
    if (result.isSuccess) {
      // A price corrected in the confirmation dialog becomes the product's
      // future default supplier cost, whether the old default was zero or wrong.
      var defaultsChanged = false;
      final defaultsByProduct = <String, ({String supplier, double cost})>{};
      for (final item in selectedItems) {
        if (item.productId.isEmpty) {
          continue;
        }
        final enteredCost = state.unitCosts[item.id] ?? 0;
        if (enteredCost <= 0 ||
            (enteredCost - item.defaultCost).abs() < 0.000001) {
          continue;
        }
        defaultsByProduct[item.productId] = (
          supplier: item.supplierName,
          cost: enteredCost,
        );
      }
      for (final entry in defaultsByProduct.entries) {
        final saved =
            await ref.read(menuRepositoryProvider).setSettlementOverride(
                  productId: entry.key,
                  requiresSettlement: true,
                  supplierName: entry.value.supplier,
                  supplierCost: entry.value.cost,
                );
        defaultsChanged = defaultsChanged || saved.isSuccess;
      }
      if (defaultsChanged) {
        ref.invalidate(menuNotifierProvider);
      }
      state = state.copyWith(isSaving: false, clearError: true);
      // The settlement writes an expense row and queues an upload.
      ref.invalidate(expensesNotifierProvider);
      unawaited(
          ref.read(syncNotifierProvider.notifier).maybeSyncAfterLocalWrite());
      await load();
      return true;
    }
    state = state.copyWith(
      isSaving: false,
      errorMessage: result.error ?? ref.read(appStringsProvider).settleFailed,
    );
    return false;
  }
}
