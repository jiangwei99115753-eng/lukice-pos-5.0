import 'package:equatable/equatable.dart';

import '../../../domain/entities/fx_exchange_entity.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../widgets/app_date_range_filter.dart';

/// Unified timeline row for the Transactions tab (sales + FX).
sealed class TransactionTimelineItem {
  DateTime get createdAt;
}

class SaleTimelineItem extends TransactionTimelineItem {
  final SaleEntity sale;
  SaleTimelineItem(this.sale);
  @override
  DateTime get createdAt => sale.createdAt;
}

class FxTimelineItem extends TransactionTimelineItem {
  final FxExchangeEntity exchange;
  FxTimelineItem(this.exchange);
  @override
  DateTime get createdAt => exchange.createdAt;
}

class TransactionsState extends Equatable {
  static const pageSize = 50;

  final bool isLoading;
  final bool isLoadingMore;
  final bool isSyncing;
  final bool isRefunding;
  final bool hasMore;
  final String? printingSaleId;
  final String? printingFxId;
  final List<SaleEntity> transactions;
  final List<FxExchangeEntity> fxExchanges;
  final Set<String> refundedSaleIds;
  final Set<String> refundedFxIds;
  final AppDateFilterPreset filterPreset;
  final DateTime? rangeStart;
  final DateTime? rangeEndExclusive;
  final String? error;

  const TransactionsState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isSyncing = false,
    this.isRefunding = false,
    this.hasMore = false,
    this.printingSaleId,
    this.printingFxId,
    this.transactions = const [],
    this.fxExchanges = const [],
    this.refundedSaleIds = const {},
    this.refundedFxIds = const {},
    this.filterPreset = AppDateFilterPreset.all,
    this.rangeStart,
    this.rangeEndExclusive,
    this.error,
  });

  /// Sales (non-refund rows) + FX exchanges, newest first.
  List<TransactionTimelineItem> get timeline {
    final items = <TransactionTimelineItem>[
      for (final sale in transactions)
        if (sale.eventType == LedgerEventType.sale) SaleTimelineItem(sale),
      for (final fx in fxExchanges)
        if (fx.eventType == FxExchangeEventType.exchange) FxTimelineItem(fx),
    ];
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  TransactionsState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    bool? isSyncing,
    bool? isRefunding,
    bool? hasMore,
    String? printingSaleId,
    String? printingFxId,
    List<SaleEntity>? transactions,
    List<FxExchangeEntity>? fxExchanges,
    Set<String>? refundedSaleIds,
    Set<String>? refundedFxIds,
    AppDateFilterPreset? filterPreset,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    String? error,
    bool clearError = false,
    bool clearPrintingSale = false,
    bool clearPrintingFx = false,
    bool clearRange = false,
  }) {
    return TransactionsState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isSyncing: isSyncing ?? this.isSyncing,
      isRefunding: isRefunding ?? this.isRefunding,
      hasMore: hasMore ?? this.hasMore,
      printingSaleId: clearPrintingSale ? null : printingSaleId ?? this.printingSaleId,
      printingFxId: clearPrintingFx ? null : printingFxId ?? this.printingFxId,
      transactions: transactions ?? this.transactions,
      fxExchanges: fxExchanges ?? this.fxExchanges,
      refundedSaleIds: refundedSaleIds ?? this.refundedSaleIds,
      refundedFxIds: refundedFxIds ?? this.refundedFxIds,
      filterPreset: filterPreset ?? this.filterPreset,
      rangeStart: clearRange ? null : rangeStart ?? this.rangeStart,
      rangeEndExclusive: clearRange ? null : rangeEndExclusive ?? this.rangeEndExclusive,
      error: clearError ? null : error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isLoadingMore,
        isSyncing,
        isRefunding,
        hasMore,
        printingSaleId,
        printingFxId,
        transactions,
        fxExchanges,
        refundedSaleIds,
        refundedFxIds,
        filterPreset,
        rangeStart,
        rangeEndExclusive,
        error,
      ];
}
