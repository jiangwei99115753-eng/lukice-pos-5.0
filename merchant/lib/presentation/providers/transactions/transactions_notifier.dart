import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/errors/app_error_codes.dart';
import '../../../domain/entities/fx_exchange_entity.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../../domain/usecases/params/ledger_query_params.dart';
import '../../../domain/usecases/params/refund_sale_params.dart';
import '../../../domain/usecases/printer_usecases.dart';
import '../../../domain/usecases/sales_usecases.dart';
import '../../widgets/app_date_range_filter.dart';
import '../sync/sync_notifier.dart';
import 'transactions_state.dart';

final transactionsNotifierProvider =
    AutoDisposeNotifierProvider<TransactionsNotifier, TransactionsState>(TransactionsNotifier.new);

class TransactionsNotifier extends AutoDisposeNotifier<TransactionsState> {
  @override
  TransactionsState build() {
    Future.microtask(load);
    return const TransactionsState(isLoading: true);
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    await _fetch(reset: true);
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearError: true);
    await _fetch(reset: false);
  }

  Future<void> applyPreset(AppDateFilterPreset preset) async {
    final range = AppDateRangeFilter.resolve(preset);
    state = state.copyWith(
      filterPreset: preset,
      rangeStart: range.start,
      rangeEndExclusive: range.endExclusive,
      clearRange: preset == AppDateFilterPreset.all,
      isLoading: true,
      clearError: true,
    );
    await _fetch(reset: true);
  }

  Future<void> applyCustomRange(DateTime start, DateTime endInclusive) async {
    final rangeStart = DateTime(start.year, start.month, start.day);
    final rangeEndExclusive =
        DateTime(endInclusive.year, endInclusive.month, endInclusive.day).add(const Duration(days: 1));
    state = state.copyWith(
      filterPreset: AppDateFilterPreset.custom,
      rangeStart: rangeStart,
      rangeEndExclusive: rangeEndExclusive,
      isLoading: true,
      clearError: true,
    );
    await _fetch(reset: true);
  }

  Future<void> _fetch({required bool reset}) async {
    final repository = ref.read(salesRepositoryProvider);
    final offset = reset ? 0 : state.transactions.length;
    final result = await GetTransactionsUsecase(repository).call(
      LedgerQueryParams(
        rangeStart: state.rangeStart,
        rangeEndExclusive: state.rangeEndExclusive,
        limit: TransactionsState.pageSize,
        offset: offset,
      ),
    );

    if (result.isFailure) {
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        error: result.error,
      );
      return;
    }

    final page = result.data!;
    final transactions = reset ? page : [...state.transactions, ...page];
    final saleIds =
        page.where((item) => item.eventType == LedgerEventType.sale).map((item) => item.id).toList(growable: false);
    final refundedResult = await FindRefundedSaleIdsUsecase(repository).call(saleIds);
    final refundedSaleIds = {
      ...?(reset ? null : state.refundedSaleIds),
      if (refundedResult.isSuccess) ...refundedResult.data!,
    };

    // FX list is reloaded on every reset (date filter); keep previous on load-more.
    var fxExchanges = state.fxExchanges;
    var refundedFxIds = state.refundedFxIds;
    if (reset) {
      final fxRepo = ref.read(fxExchangeRepositoryProvider);
      final fxResult = await fxRepo.listForRange(
        rangeStart: state.rangeStart,
        rangeEndExclusive: state.rangeEndExclusive,
        limit: 200,
      );
      if (fxResult.isSuccess) {
        fxExchanges = fxResult.data!;
      }
      final fxRefunded = await fxRepo.refundedIds();
      if (fxRefunded.isSuccess) {
        refundedFxIds = fxRefunded.data!;
      }
    }

    state = state.copyWith(
      isLoading: false,
      isLoadingMore: false,
      transactions: transactions,
      fxExchanges: fxExchanges,
      refundedSaleIds: refundedSaleIds,
      refundedFxIds: refundedFxIds,
      hasMore: page.length >= TransactionsState.pageSize,
      clearError: true,
    );
  }

  Future<bool> refund({
    required String saleId,
    required String reason,
  }) async {
    state = state.copyWith(isRefunding: true, clearError: true);
    final repository = ref.read(salesRepositoryProvider);
    final result = await RefundSaleUsecase(repository).call(
      RefundSaleParams(saleId: saleId, reason: reason),
    );
    if (result.isFailure) {
      state = state.copyWith(isRefunding: false, error: result.error);
      return false;
    }

    final printError = await _printSaleIfConfigured(result.data!);
    await load();
    state = state.copyWith(
      isRefunding: false,
      error: printError == null ? null : AppErrors.warningOf(AppErrors.refundPrintFailed),
      clearError: printError == null,
    );

    unawaited(ref.read(syncNotifierProvider.notifier).maybeSyncAfterLocalWrite());

    return true;
  }

  Future<bool> refundFx({
    required String exchangeId,
    required String reason,
  }) async {
    state = state.copyWith(isRefunding: true, clearError: true);
    final result = await ref.read(fxExchangeRepositoryProvider).refundExchange(
          exchangeId: exchangeId,
          reason: reason,
        );
    if (result.isFailure) {
      state = state.copyWith(isRefunding: false, error: result.error);
      return false;
    }

    final printError = await _printFxIfConfigured(result.data!);
    await load();
    state = state.copyWith(
      isRefunding: false,
      error: printError == null ? null : AppErrors.warningOf(AppErrors.refundPrintFailed),
      clearError: printError == null,
    );
    unawaited(ref.read(syncNotifierProvider.notifier).maybeSyncAfterLocalWrite());
    return true;
  }

  Future<bool> reprint(SaleEntity sale) async {
    state = state.copyWith(printingSaleId: sale.id, clearError: true);
    final repository = ref.read(printerRepositoryProvider);
    await repository.ensureDefaultBuiltInPrinter();

    if (repository.selectedPrinter == null) {
      state = state.copyWith(
        clearPrintingSale: true,
        error: AppErrors.warningOf(AppErrors.printerUnavailable),
      );
      return false;
    }

    final result = await PrintSaleUsecase(repository).call(sale);

    if (result.isFailure) {
      state = state.copyWith(
        clearPrintingSale: true,
        error: result.error,
      );
      return false;
    }

    state = state.copyWith(clearPrintingSale: true);
    return true;
  }

  Future<bool> reprintFx(FxExchangeEntity exchange) async {
    state = state.copyWith(printingFxId: exchange.id, clearError: true);
    final repository = ref.read(printerRepositoryProvider);
    await repository.ensureDefaultBuiltInPrinter();

    if (repository.selectedPrinter == null) {
      state = state.copyWith(
        clearPrintingFx: true,
        error: AppErrors.warningOf(AppErrors.printerUnavailable),
      );
      return false;
    }

    final result = await repository.printFxExchange(exchange);
    if (result.isFailure) {
      state = state.copyWith(clearPrintingFx: true, error: result.error);
      return false;
    }

    state = state.copyWith(clearPrintingFx: true);
    return true;
  }

  Future<String?> _printSaleIfConfigured(SaleEntity sale) async {
    final repository = ref.read(printerRepositoryProvider);
    // Auto-print only when a front printer is already assigned.
    if (repository.frontPrinter == null && repository.selectedPrinter == null) {
      return null;
    }

    final result = await PrintSaleUsecase(repository).call(sale);
    return result.error;
  }

  Future<String?> _printFxIfConfigured(FxExchangeEntity exchange) async {
    final repository = ref.read(printerRepositoryProvider);
    if (repository.frontPrinter == null && repository.selectedPrinter == null) {
      return null;
    }
    final result = await repository.printFxExchange(exchange);
    return result.error;
  }
}
