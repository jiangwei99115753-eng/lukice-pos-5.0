import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/config/sync_policy.dart';
import '../../../core/errors/app_error_codes.dart';
import '../../../domain/usecases/params/no_param.dart';
import '../../../domain/usecases/sync_usecases.dart';
import '../auth/auth_notifier.dart';
import 'sync_state.dart';

final syncNotifierProvider = NotifierProvider<SyncNotifier, SyncState>(SyncNotifier.new);

class SyncNotifier extends Notifier<SyncState> with WidgetsBindingObserver {
  Timer? _timer;
  bool _rerunLedgers = false;
  bool _rerunFull = false;
  bool _gate = false;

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
      await _refreshSessionForSync();
      await sync(force: true);
    }
  }

  Future<void> loadStatus() async {
    final repository = ref.read(syncRepositoryProvider);
    final statusResult = await GetSyncStatusUsecase(repository).call(const NoParam());
    final failedResult = await ListFailedSyncItemsUsecase(repository).call(const NoParam());
    final pendingResult = await ListUnuploadedSyncItemsUsecase(repository).call(const NoParam());

    if (statusResult.isFailure) {
      state = state.copyWith(isLoading: false, error: statusResult.error);
      return;
    }

    state = state.copyWith(
      isLoading: false,
      status: statusResult.data!,
      failedItems: failedResult.isSuccess ? failedResult.data! : const [],
      pendingItems: pendingResult.isSuccess ? pendingResult.data! : const [],
      clearError: true,
    );
  }

  Future<bool> _refreshSessionForSync() async {
    if (!AppConfig.isApiConfigured) {
      return ref.read(authNotifierProvider).session != null;
    }
    return ref.read(authNotifierProvider.notifier).refreshSessionIfOnline();
  }

  Future<void> _handleSyncSessionFailure(String? error) async {
    if (!AppErrors.isSessionExpiredCode(error)) {
      return;
    }
    await ref.read(authNotifierProvider.notifier).onSessionExpiredFromCloud();
    state = state.copyWith(error: AppErrors.warningOf(AppErrors.sessionExpired));
  }

  Future<void> maybeSyncAfterLocalWrite() async {
    await syncLedgers();
  }

  bool _defer({required bool full}) {
    _rerunLedgers = true;
    if (full) {
      _rerunFull = true;
    }
    return false;
  }

  Future<bool> syncLedgers() async {
    if (_gate || state.isSyncing) {
      return _defer(full: false);
    }
    _gate = true;
    try {
      if (!AppConfig.isApiConfigured) {
        return false;
      }

      if (!await _refreshSessionForSync()) {
        await loadStatus();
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
        await _handleSyncSessionFailure(result.error);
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
    } finally {
      if (state.isSyncing) {
        state = state.copyWith(isSyncing: false);
      }
      _gate = false;
      _drainLedgerRerun();
    }
  }

  void _drainLedgerRerun() {
    if (_rerunFull) {
      _rerunFull = false;
      _rerunLedgers = false;
      unawaited(sync(force: true));
      return;
    }
    if (!_rerunLedgers) {
      return;
    }
    _rerunLedgers = false;
    unawaited(syncLedgers());
  }

  Future<bool> sync({bool force = false}) async {
    if (_gate || state.isSyncing) {
      return _defer(full: force);
    }
    _gate = true;
    var handedOff = false;
    try {
      if (!AppConfig.isApiConfigured) {
        return false;
      }

      if (!await _refreshSessionForSync()) {
        await loadStatus();
        return false;
      }

      final prefs = ref.read(sharedPreferencesProvider);
      final lastMs = prefs.getInt(SyncPolicy.prefsLastAutoSyncAt);
      final dueByTime = lastMs == null ||
          DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastMs)) >= SyncPolicy.autoSyncInterval;
      if (!force && !dueByTime) {
        handedOff = true;
        _gate = false;
        return syncLedgers();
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
        await _handleSyncSessionFailure(result.error);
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
    } finally {
      if (!handedOff) {
        if (state.isSyncing) {
          state = state.copyWith(isSyncing: false);
        }
        _gate = false;
        _drainLedgerRerun();
      }
    }
  }

  Future<bool> forceUploadNow() async {
    if (_gate || state.isSyncing) {
      return _defer(full: true);
    }

    if (!AppConfig.isApiConfigured) {
      state = state.copyWith(error: AppErrors.warningOf(AppErrors.apiNotConfigured));
      return false;
    }

    await ref.read(syncRepositoryProvider).retryFailedItems();
    await loadStatus();

    if (!await _refreshSessionForSync()) {
      await loadStatus();
      return false;
    }

    for (var round = 0; round < 20; round++) {
      final pending =
          (state.status?.pendingSales ?? 0) + (state.status?.pendingExpenses ?? 0) + (state.status?.failedItems ?? 0);
      if (pending == 0) {
        break;
      }

      final ok = await syncLedgers();
      if (!ok) {
        await loadStatus();
        return false;
      }

      await loadStatus();
    }

    await ref.read(syncRepositoryProvider).markCompleted(DateTime.now());
    await loadStatus();
    final status = state.status;
    final queueEmpty = state.pendingItems.isEmpty &&
        (status?.pendingSales ?? 0) + (status?.pendingExpenses ?? 0) + (status?.failedItems ?? 0) == 0;
    return queueEmpty;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_onResume());
    }
  }

  Future<void> _onResume() async {
    await _refreshSessionForSync();
    await sync(force: true);
  }
}
