import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../domain/entities/sale_entity.dart';
import '../../../domain/usecases/expense_usecases.dart';
import '../../../domain/usecases/params/create_expense_params.dart';
import '../../../domain/usecases/params/ledger_query_params.dart';
import '../../widgets/app_date_range_filter.dart';
import '../sync/sync_notifier.dart';
import 'expenses_state.dart';

final expensesNotifierProvider = AutoDisposeNotifierProvider<ExpensesNotifier, ExpensesState>(ExpensesNotifier.new);

class ExpensesNotifier extends AutoDisposeNotifier<ExpensesState> {
  @override
  ExpensesState build() {
    Future.microtask(_initialize);
    return const ExpensesState(isLoading: true);
  }

  Future<void> _initialize() async {
    await ref.read(syncNotifierProvider.notifier).loadStatus();
    await load();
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
    final repository = ref.read(expenseRepositoryProvider);
    final query = LedgerQueryParams(
      rangeStart: state.rangeStart,
      rangeEndExclusive: state.rangeEndExclusive,
      limit: ExpensesState.pageSize,
      offset: reset ? 0 : state.expenses.length,
    );
    final result = await GetExpensesUsecase(repository).call(query);
    if (result.isFailure) {
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        error: result.error,
      );
      return;
    }

    final page = result.data!;
    final expenses = reset ? page : [...state.expenses, ...page];
    final summary = await GetExpensesSummaryUsecase(repository).call(query);

    state = state.copyWith(
      isLoading: false,
      isLoadingMore: false,
      expenses: expenses,
      hasMore: page.length >= ExpensesState.pageSize,
      summaryCount: summary.isSuccess ? summary.data!.count : expenses.length,
      summaryTotal:
          summary.isSuccess ? summary.data!.total : expenses.fold<double>(0, (sum, expense) => sum + expense.amount),
      clearError: true,
    );
  }

  Future<bool> create({
    required DateTime date,
    required String type,
    required String? category,
    required double amount,
    required PaymentMethod paymentMethod,
    required String? note,
  }) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final repository = ref.read(expenseRepositoryProvider);
    final result = await CreateExpenseUsecase(repository).call(
      CreateExpenseParams(
        date: date,
        type: type,
        category: category,
        amount: amount,
        paymentMethod: paymentMethod,
        note: note,
      ),
    );
    if (result.isFailure) {
      state = state.copyWith(isSaving: false, error: result.error);
      return false;
    }

    final expense = result.data!;
    // Fast local write unlocks UI; Google upload runs in background (no menu sync).
    state = state.copyWith(
      isSaving: false,
      expenses: [expense, ...state.expenses],
      summaryCount: state.summaryCount + 1,
      summaryTotal: state.summaryTotal + expense.amount,
    );
    unawaited(ref.read(syncNotifierProvider.notifier).maybeSyncAfterLocalWrite());
    return true;
  }
}
