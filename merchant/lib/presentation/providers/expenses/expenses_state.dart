import 'package:equatable/equatable.dart';

import '../../../domain/entities/expense_entity.dart';
import '../../widgets/app_date_range_filter.dart';

class ExpensesState extends Equatable {
  static const pageSize = 50;

  final bool isLoading;
  final bool isLoadingMore;
  final bool isSaving;
  final bool isSyncing;
  final bool hasMore;
  final List<ExpenseEntity> expenses;
  final int summaryCount;
  final double summaryTotal;
  final AppDateFilterPreset filterPreset;
  final DateTime? rangeStart;
  final DateTime? rangeEndExclusive;
  final String? error;

  const ExpensesState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isSaving = false,
    this.isSyncing = false,
    this.hasMore = false,
    this.expenses = const [],
    this.summaryCount = 0,
    this.summaryTotal = 0,
    this.filterPreset = AppDateFilterPreset.all,
    this.rangeStart,
    this.rangeEndExclusive,
    this.error,
  });

  double get total => summaryTotal;

  ExpensesState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    bool? isSaving,
    bool? isSyncing,
    bool? hasMore,
    List<ExpenseEntity>? expenses,
    int? summaryCount,
    double? summaryTotal,
    AppDateFilterPreset? filterPreset,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    String? error,
    bool clearError = false,
    bool clearRange = false,
  }) {
    return ExpensesState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isSaving: isSaving ?? this.isSaving,
      isSyncing: isSyncing ?? this.isSyncing,
      hasMore: hasMore ?? this.hasMore,
      expenses: expenses ?? this.expenses,
      summaryCount: summaryCount ?? this.summaryCount,
      summaryTotal: summaryTotal ?? this.summaryTotal,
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
        isSaving,
        isSyncing,
        hasMore,
        expenses,
        summaryCount,
        summaryTotal,
        filterPreset,
        rangeStart,
        rangeEndExclusive,
        error,
      ];
}
