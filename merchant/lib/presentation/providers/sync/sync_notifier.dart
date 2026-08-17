import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/config/sync_policy.dart';
import '../../../domain/usecases/params/no_param.dart';
import '../../../domain/usecases/sync_usecases.dart';
import 'sync_state.dart';

final syncNotifierProvider = NotifierProvider<SyncNotifier, SyncState>(SyncNotifier.new);

class SyncNotifier extends Notifier<SyncState> with WidgetsBindingObserver {
  Timer? _timer;
  bool _rerunLedgers = false;

  @override
  SyncState build() {
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(this);
      _timer?.cancel();
    });
    _timer = Timer.periodic(SyncPolicy.autoSyncInterval, (_) => unawaited(sync()));
    Future.microtask(_initialize);

    return SyncState(
      isConfigured: AppConfig.isApiConfigured,
      isLoading: true,
    );
  }

  Future<void> _initialize() async {
    await loadStatus();
    if (AppConfig.isApiConfigured) {
      await sync(force: true);
    }
  }

  Future<void> loadStatus() async {
    final repository = ref.read(syncRepositoryProvider);
    final statusResult = await GetSyncStatusUsecase(repository).call(const NoParam());
    final failedResult = await ListFailedSyncItemsUsecase(repository).call(const NoParam());

    if (statusResult.isFailure) {
      state = state.copyWith(isLoading: false, error: statusResult.error);
      return;
    }

    state = state.copyWith(
      isLoading: false,
      status: statusResult.data!,
      failedItems: failedResult.isSuccess ? failedResult.data! : const [],
      clearError: true,
    );
  }

  /// After a local sale/expense write: upload ledgers in background (no menu pull).
  /// Callers must [unawaited] this so the UI unlocks immediately.
  Future<void> maybeSyncAfterLocalWrite() async {
    await syncLedgers();
  }

  /// Upload pending sales + expenses only. Safe to fire after every local write.
  Future<bool> syncLedgers() async {
    if (state.isSyncing) {
      _rerunLedgers = true;
      return false;
    }

    if (!AppConfig.isApiConfigured) {
      return false;
    }

    state = state.copyWith(isSyncing: true, clearError: true);
    final result = await SyncLedgersUsecase(
      syncRepository: ref.read(syncRepositoryProvider),
      salesRepository: ref.read(salesRepositoryProvider),
      expenseRepository: ref.read(expenseRepositoryProvider),
      settlementRepository: ref.read(settlementRepositoryProvider),
      fxExchangeRepository: ref.read(fxExchangeRepositoryProvider),
    ).call(const NoParam());

    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setInt(SyncPolicy.prefsLastAutoSyncAt, DateTime.now().millisecondsSinceEpoch);

    if (result.isFailure) {
      state = state.copyWith(isSyncing: false, error: result.error);
      await loadStatus();
      _drainLedgerRerun();
      return false;
    }

    state = state.copyWith(
      isSyncing: false,
      status: result.data,
      clearError: true,
    );
    await loadStatus();
    _drainLedgerRerun();
    return true;
  }

  void _drainLedgerRerun() {
    if (!_rerunLedgers) {
      return;
    }
    _rerunLedgers = false;
    unawaited(syncLedgers());
  }

  /// Full sync (ledgers + menu). [force] bypasses the hourly gate (startup).
  Future<bool> sync({bool force = false}) async {
    if (state.isSyncing) {
      return false;
    }

    if (!AppConfig.isApiConfigured) {
      return false;
    }

    final prefs = ref.read(sharedPreferencesProvider);
    final lastMs = prefs.getInt(SyncPolicy.prefsLastAutoSyncAt);
    final dueByTime = lastMs == null ||
        DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastMs)) >= SyncPolicy.autoSyncInterval;
    if (!force && !dueByTime) {
      final pending = (state.status?.pendingSales ?? 0) + (state.status?.pendingExpenses ?? 0);
      if (pending < SyncPolicy.batchSize) {
        return false;
      }
    }

    state = state.copyWith(isSyncing: true, clearError: true);
    final result = await SyncAllUsecase(
      syncRepository: ref.read(syncRepositoryProvider),
      salesRepository: ref.read(salesRepositoryProvider),
      expenseRepository: ref.read(expenseRepositoryProvider),
      menuRepository: ref.read(menuRepositoryProvider),
      settlementRepository: ref.read(settlementRepositoryProvider),
      fxExchangeRepository: ref.read(fxExchangeRepositoryProvider),
    ).call(const NoParam());

    await prefs.setInt(SyncPolicy.prefsLastAutoSyncAt, DateTime.now().millisecondsSinceEpoch);

    if (result.isFailure) {
      state = state.copyWith(isSyncing: false, error: result.error);
      await loadStatus();
      return false;
    }

    state = state.copyWith(
      isSyncing: false,
      status: result.data,
      clearError: true,
    );
    await loadStatus();
    return true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(sync());
    }
  }
}
