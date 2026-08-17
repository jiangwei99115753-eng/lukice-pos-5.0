import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/services/exchange/exchange_rate_service.dart';
import '../../../core/services/exchange/fx_currency.dart';
import '../../../core/services/exchange/fx_daily_rate.dart';
import '../../../core/services/exchange/fx_rate_local_datasource.dart';
import '../../../core/services/exchange/fx_rate_remote_datasource.dart';
import '../../../domain/entities/fx_exchange_entity.dart';
import '../auth/auth_notifier.dart';
import '../sync/sync_notifier.dart';
import '../transactions/transactions_notifier.dart';

final fxRateLocalDatasourceProvider = Provider<FxRateLocalDatasource>((ref) {
  return FxRateLocalDatasource();
});

final fxRateRemoteDatasourceProvider = Provider<FxRateRemoteDatasource>((ref) {
  return FxRateRemoteDatasource(ref.watch(appsScriptApiClientProvider));
});

final exchangeRateServiceProvider = Provider<ExchangeRateService>((ref) {
  return ExchangeRateService(
    local: ref.watch(fxRateLocalDatasourceProvider),
    remote: ref.watch(fxRateRemoteDatasourceProvider),
  );
});

/// Shop perspective: buy foreign from customer, or sell foreign to customer.
enum FxDealSide { buy, sell }

const Object _unset = Object();

class ExchangeRatesState {
  final String businessDate;
  final List<FxBoardEntry> board;
  final List<FxExchangeEntity> recent;
  final bool loading;
  final String? error;
  final String? statusMessage;
  final FxDealSide dealSide;
  final FxCurrency foreignCurrency;
  final bool amountInForeign;
  final String amountText;
  final double? foreignAmount;
  final double? lakAmount;
  final double? rateToLak;

  const ExchangeRatesState({
    required this.businessDate,
    this.board = const [],
    this.recent = const [],
    this.loading = false,
    this.error,
    this.statusMessage,
    this.dealSide = FxDealSide.buy,
    this.foreignCurrency = FxCurrency.usd,
    this.amountInForeign = true,
    this.amountText = '1',
    this.foreignAmount,
    this.lakAmount,
    this.rateToLak,
  });

  /// Ledger / convert: customer side → shop payout side.
  FxCurrency get fromCurrency =>
      dealSide == FxDealSide.buy ? foreignCurrency : FxCurrency.lak;

  FxCurrency get toCurrency =>
      dealSide == FxDealSide.buy ? FxCurrency.lak : foreignCurrency;

  double? get fromAmount => dealSide == FxDealSide.buy ? foreignAmount : lakAmount;

  double? get toAmount => dealSide == FxDealSide.buy ? lakAmount : foreignAmount;

  double? get receivedAmount => fromAmount;

  FxCurrency get receivedCurrency => fromCurrency;

  double? get paidAmount => toAmount;

  FxCurrency get paidCurrency => toCurrency;

  bool get canConfirm =>
      (foreignAmount ?? 0) > 0 &&
      (lakAmount ?? 0) > 0 &&
      foreignCurrency != FxCurrency.lak;

  ExchangeRatesState copyWith({
    String? businessDate,
    List<FxBoardEntry>? board,
    List<FxExchangeEntity>? recent,
    bool? loading,
    String? error,
    String? statusMessage,
    FxDealSide? dealSide,
    FxCurrency? foreignCurrency,
    bool? amountInForeign,
    String? amountText,
    Object? foreignAmount = _unset,
    Object? lakAmount = _unset,
    Object? rateToLak = _unset,
    bool clearError = false,
    bool clearStatus = false,
  }) {
    return ExchangeRatesState(
      businessDate: businessDate ?? this.businessDate,
      board: board ?? this.board,
      recent: recent ?? this.recent,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      dealSide: dealSide ?? this.dealSide,
      foreignCurrency: foreignCurrency ?? this.foreignCurrency,
      amountInForeign: amountInForeign ?? this.amountInForeign,
      amountText: amountText ?? this.amountText,
      foreignAmount:
          identical(foreignAmount, _unset) ? this.foreignAmount : foreignAmount as double?,
      lakAmount: identical(lakAmount, _unset) ? this.lakAmount : lakAmount as double?,
      rateToLak: identical(rateToLak, _unset) ? this.rateToLak : rateToLak as double?,
    );
  }
}

class ExchangeRatesNotifier extends StateNotifier<ExchangeRatesState> {
  ExchangeRatesNotifier(this._ref)
      : super(ExchangeRatesState(businessDate: ExchangeRateService.todayBusinessDate())) {
    Future.microtask(load);
  }

  final Ref _ref;

  ExchangeRateService get _service => _ref.read(exchangeRateServiceProvider);

  String? get _userId => _ref.read(authNotifierProvider).session?.user.id;

  Future<void> load() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final token = _ref.read(authNotifierProvider).session?.token;
      if (token != null &&
          token.isNotEmpty &&
          await _service.needsMorningGoogleRefresh(state.businessDate)) {
        try {
          await _service.refreshGoogle(token: token, businessDate: state.businessDate);
        } catch (_) {
          // Soft-fail: still show last board.
        }
      }
      final board = await _service.loadBoard(state.businessDate, userId: _userId);
      final recentResult = await _ref.read(fxExchangeRepositoryProvider).listRecent();
      state = state.copyWith(
        board: board,
        recent: recentResult.isSuccess ? recentResult.data! : const [],
        loading: false,
      );
      await _recompute();
    } catch (e) {
      state = state.copyWith(loading: false, error: '$e');
    }
  }

  Future<void> setBusinessDate(DateTime date) async {
    state = state.copyWith(
      businessDate: ExchangeRateService.businessDateOf(date),
      clearStatus: true,
    );
    await load();
  }

  Future<void> refreshGoogle() async {
    final token = _ref.read(authNotifierProvider).session?.token;
    if (token == null || token.isEmpty) {
      state = state.copyWith(error: 'Not signed in');
      return;
    }
    state = state.copyWith(loading: true, clearError: true, clearStatus: true);
    try {
      final result = await _service.refreshGoogle(
        token: token,
        businessDate: state.businessDate,
      );
      final board = await _service.loadBoard(state.businessDate, userId: _userId);
      state = state.copyWith(
        board: board,
        loading: false,
        statusMessage: 'Rates updated (${result.written})',
      );
      await _recompute();
    } catch (e) {
      state = state.copyWith(loading: false, error: '$e');
    }
  }

  Future<void> saveManual({
    required FxCurrency currency,
    required double buyRateToLak,
    required double sellRateToLak,
  }) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      await _service.saveManualRate(
        businessDate: state.businessDate,
        currency: currency,
        buyRateToLak: buyRateToLak,
        sellRateToLak: sellRateToLak,
      );
      final board = await _service.loadBoard(state.businessDate, userId: _userId);
      state = state.copyWith(
        board: board,
        loading: false,
        statusMessage: '${currency.code} saved',
      );
      await _recompute();
    } catch (e) {
      state = state.copyWith(loading: false, error: '$e');
    }
  }

  Future<void> recordCurrentExchange() async {
    final fromAmount = state.fromAmount;
    final toAmount = state.toAmount;
    if (!state.canConfirm || fromAmount == null || toAmount == null) {
      state = state.copyWith(error: 'Need a valid conversion first');
      return;
    }

    state = state.copyWith(loading: true, clearError: true, clearStatus: true);
    try {
      final fromRate = await _service.effectiveRate(
        businessDate: state.businessDate,
        currency: state.fromCurrency,
        userId: _userId,
      );
      final toRate = await _service.effectiveRate(
        businessDate: state.businessDate,
        currency: state.toCurrency,
        userId: _userId,
      );
      final source = _rateSourceLabel(fromRate, toRate);
      final applied = state.rateToLak;
      final fromRateToLak = state.fromCurrency == FxCurrency.lak ? 1.0 : applied;
      final toRateToLak = state.toCurrency == FxCurrency.lak ? 1.0 : applied;

      final result = await _ref.read(fxExchangeRepositoryProvider).recordExchange(
            businessDate: state.businessDate,
            fromCurrency: state.fromCurrency,
            fromAmount: fromAmount,
            toCurrency: state.toCurrency,
            toAmount: toAmount,
            fromRateToLak: fromRateToLak,
            toRateToLak: toRateToLak,
            rateSource: source,
          );
      if (result.isFailure) {
        state = state.copyWith(loading: false, error: result.error);
        return;
      }
      final saved = result.data!;
      final recentResult = await _ref.read(fxExchangeRepositoryProvider).listRecent();
      final board = await _service.loadBoard(state.businessDate, userId: _userId);
      state = state.copyWith(
        loading: false,
        board: board,
        recent: recentResult.isSuccess ? recentResult.data! : state.recent,
        statusMessage: 'Exchange recorded',
      );
      unawaited(_printFxInBackground(saved));
      unawaited(_ref.read(syncNotifierProvider.notifier).maybeSyncAfterLocalWrite());
      unawaited(Future(() => _ref.invalidate(transactionsNotifierProvider)));
    } catch (e) {
      state = state.copyWith(loading: false, error: '$e');
    }
  }

  Future<void> _printFxInBackground(FxExchangeEntity exchange) async {
    try {
      final printer = _ref.read(printerRepositoryProvider);
      if (printer.frontPrinter == null && printer.selectedPrinter == null) return;
      await printer.printFxExchange(exchange);
    } catch (_) {
      // Soft-fail: ledger already saved.
    }
  }

  String _rateSourceLabel(FxDailyRate? from, FxDailyRate? to) {
    final sources = <String>{
      if (from != null && from.currency != FxCurrency.lak) from.source.storage,
      if (to != null && to.currency != FxCurrency.lak) to.source.storage,
    };
    if (sources.isEmpty) return 'lak';
    if (sources.length == 1) return sources.first;
    return sources.join('+');
  }

  void setDealSide(FxDealSide side) {
    state = state.copyWith(dealSide: side, clearError: true);
    Future.microtask(_recompute);
  }

  void setForeignCurrency(FxCurrency currency) {
    if (currency == FxCurrency.lak) return;
    state = state.copyWith(foreignCurrency: currency, clearError: true);
    Future.microtask(_recompute);
  }

  /// Kept for callers that still tap a board tile as "select foreign".
  void setFrom(FxCurrency currency) => setForeignCurrency(currency);

  void setAmountInForeign(bool value) {
    if (state.amountInForeign == value) return;
    final nextText = value
        ? (state.foreignAmount == null ? state.amountText : _amountToText(state.foreignAmount!))
        : (state.lakAmount == null ? state.amountText : _amountToText(state.lakAmount!));
    state = state.copyWith(
      amountInForeign: value,
      amountText: nextText,
      clearError: true,
    );
    Future.microtask(_recompute);
  }

  void setAmountText(String text) {
    state = state.copyWith(amountText: text, clearError: true);
    Future.microtask(_recompute);
  }

  String _amountToText(double value) {
    if (value >= 100) return value.toStringAsFixed(0);
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    if (value >= 1) return value.toStringAsFixed(2);
    return value.toStringAsFixed(4);
  }

  Future<void> _recompute() async {
    final amount = double.tryParse(state.amountText.replaceAll(',', '').trim());
    if (amount == null || amount <= 0) {
      final rateRow = await _service.effectiveRate(
        businessDate: state.businessDate,
        currency: state.foreignCurrency,
        userId: _userId,
      );
      state = state.copyWith(
        foreignAmount: null,
        lakAmount: null,
        rateToLak: rateRow?.rateForBuy(state.dealSide == FxDealSide.buy),
      );
      return;
    }

    final deal = await _service.convertDeal(
      businessDate: state.businessDate,
      foreignCurrency: state.foreignCurrency,
      buyForeign: state.dealSide == FxDealSide.buy,
      amountInForeign: state.amountInForeign,
      amount: amount,
      userId: _userId,
    );
    state = state.copyWith(
      foreignAmount: deal.foreign,
      lakAmount: deal.lak,
      rateToLak: deal.rate,
    );
  }
}

final exchangeRatesNotifierProvider =
    StateNotifierProvider.autoDispose<ExchangeRatesNotifier, ExchangeRatesState>((ref) {
  return ExchangeRatesNotifier(ref);
});
