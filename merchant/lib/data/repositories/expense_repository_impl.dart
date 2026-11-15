import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/common/result.dart';
import '../../core/config/app_config.dart';
import '../../core/config/sync_policy.dart';
import '../../core/errors/app_error_codes.dart';
import '../../core/services/sales/sale_pricing_service.dart';
import '../../core/services/sync/daily_upload_budget.dart';
import '../../core/services/sync/sync_upload_policy.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/repositories/expense_repository.dart';
import '../../domain/usecases/params/create_expense_params.dart';
import '../datasources/interfaces/auth_datasource.dart';
import '../datasources/interfaces/expense_datasource.dart';
import '../models/auth_session_model.dart';
import '../models/expense_model.dart';

class ExpenseRepositoryImpl implements ExpenseRepository {
  static const _uuid = Uuid();

  final ExpenseLocalDatasource _localDatasource;
  final ExpenseRemoteDatasource _remoteDatasource;
  final AuthLocalDatasource _authLocalDatasource;
  final SharedPreferences _sharedPreferences;

  ExpenseRepositoryImpl({
    required ExpenseLocalDatasource localDatasource,
    required ExpenseRemoteDatasource remoteDatasource,
    required AuthLocalDatasource authLocalDatasource,
    required SharedPreferences sharedPreferences,
  })  : _localDatasource = localDatasource,
        _remoteDatasource = remoteDatasource,
        _authLocalDatasource = authLocalDatasource,
        _sharedPreferences = sharedPreferences;

  @override
  Future<Result<ExpenseEntity>> createExpense(CreateExpenseParams params) async {
    try {
      final type = _optionalText(params.type);
      if (type == null) {
        return Result.failure('Enter an expense type.');
      }
      if (!params.amount.isFinite || params.amount <= 0) {
        return Result.failure('Expense amount must be greater than 0.');
      }

      final session = await _requireSession();
      final expense = ExpenseModel(
        id: _uuid.v4(),
        deviceId: session.device.id,
        userId: session.user.id,
        date: DateTime(params.date.year, params.date.month, params.date.day),
        type: type,
        category: _optionalText(params.category),
        amount: SalePricingService.money(params.amount),
        paymentMethod: params.paymentMethod,
        note: _optionalText(params.note),
        createdAt: DateTime.now(),
        syncStatus: ExpenseSyncStatus.pending,
      );
      final persistedExpense = await _localDatasource.createExpense(expense);
      return Result.success(persistedExpense);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<List<ExpenseEntity>>> getExpenses({
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final session = await _requireSession();
      return Result.success(
        await _localDatasource.getExpenses(
          userId: session.user.id,
          rangeStart: rangeStart,
          rangeEndExclusive: rangeEndExclusive,
          limit: limit,
          offset: offset,
        ),
      );
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<({int count, double total})>> getExpensesSummary({
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
  }) async {
    try {
      final session = await _requireSession();
      return Result.success(
        await _localDatasource.getExpensesSummary(
          userId: session.user.id,
          rangeStart: rangeStart,
          rangeEndExclusive: rangeEndExclusive,
        ),
      );
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<int>> syncPendingExpenses() async {
    try {
      if (!AppConfig.isApiConfigured) {
        return Result.success(0);
      }

      final session = await _requireSession();
      final budget = DailyUploadBudget(_sharedPreferences);
      if (budget.isExhausted) {
        return Result.failureCode(AppErrors.dailyUploadLimit);
      }

      final pendingExpenses = await _localDatasource.getPendingExpenses(
        userId: session.user.id,
        limit: SyncPolicy.batchSize,
      );
      if (pendingExpenses.isEmpty) {
        return Result.success(0);
      }

      final syncedCount = await _uploadExpenseChunk(
        session: session,
        budget: budget,
        expenses: pendingExpenses,
      );
      return Result.success(syncedCount);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  Future<int> _uploadExpenseChunk({
    required AuthSessionModel session,
    required DailyUploadBudget budget,
    required List<ExpenseModel> expenses,
  }) async {
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        final results = await _remoteDatasource.uploadExpensesBatch(
          token: session.token,
          expenses: expenses,
        );
        return _applyExpenseUploadResults(
          session: session,
          budget: budget,
          expenses: expenses,
          results: results,
        );
      } catch (error) {
        if (isTransientUploadError(error) && attempt < 3) {
          await Future<void>.delayed(transientRetryDelay(attempt));
          continue;
        }
        var syncedCount = 0;
        for (final expense in expenses) {
          if (budget.isExhausted) {
            await _markExpenseDailyLimit(expense.id);
            return syncedCount;
          }
          if (await _uploadOneExpense(session: session, budget: budget, expense: expense)) {
            syncedCount += 1;
          }
        }
        return syncedCount;
      }
    }
    return 0;
  }

  Future<int> _applyExpenseUploadResults({
    required AuthSessionModel session,
    required DailyUploadBudget budget,
    required List<ExpenseModel> expenses,
    required List<ExpenseUploadResult> results,
  }) async {
    final resultsById = {for (final row in results) row.id: row};
    var syncedCount = 0;
    for (final expense in expenses) {
      if (budget.isExhausted) {
        await _markExpenseDailyLimit(expense.id);
        break;
      }
      final result = resultsById[expense.id];
      if (result != null && result.ok) {
        await _localDatasource.markSynced(expenseId: expense.id, uploadedAt: result.uploadedAt!);
        if (!result.duplicate) {
          await budget.recordSuccess();
        }
        syncedCount += 1;
        continue;
      }
      if (result?.error != null &&
          await _reconcileExpenseOrMarkFailed(
            session: session,
            budget: budget,
            expense: expense,
            error: result!.error!,
          )) {
        syncedCount += 1;
        continue;
      }
      if (await _uploadOneExpense(session: session, budget: budget, expense: expense)) {
        syncedCount += 1;
      }
    }
    return syncedCount;
  }

  Future<bool> _uploadOneExpense({
    required AuthSessionModel session,
    required DailyUploadBudget budget,
    required ExpenseModel expense,
  }) async {
    Object? lastError;
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        final uploadedAt = await _remoteDatasource.uploadExpense(token: session.token, expense: expense);
        await _localDatasource.markSynced(expenseId: expense.id, uploadedAt: uploadedAt);
        await budget.recordSuccess();
        return true;
      } catch (error) {
        lastError = error;
        if (isTransientUploadError(error) && attempt < 3) {
          await Future<void>.delayed(transientRetryDelay(attempt));
          continue;
        }
        break;
      }
    }
    return _reconcileExpenseOrMarkFailed(
      session: session,
      budget: budget,
      expense: expense,
      error: lastError ?? 'Sync failed',
    );
  }

  Future<bool> _reconcileExpenseOrMarkFailed({
    required AuthSessionModel session,
    required DailyUploadBudget budget,
    required ExpenseModel expense,
    required Object error,
  }) async {
    final code = AppErrors.normalize(error);
    if (!AppErrors.isSessionExpiredCode(code) && code != AppErrors.dailyUploadLimit.code) {
      try {
        final uploadedAt = await _remoteDatasource.uploadExpense(token: session.token, expense: expense);
        await _localDatasource.markSynced(expenseId: expense.id, uploadedAt: uploadedAt);
        return true;
      } catch (_) {
        // Still failing — fall through to markFailed.
      }
    }

    await _localDatasource.markFailed(
      expenseId: expense.id,
      error: AppErrors.warningFrom(error),
      nextAttemptAt: code == AppErrors.dailyUploadLimit.code
          ? DailyUploadBudget.nextUtcMidnight()
          : transientNextAttemptAt(error),
    );
    return false;
  }

  Future<void> _markExpenseDailyLimit(String expenseId) async {
    await _localDatasource.markFailed(
      expenseId: expenseId,
      error: AppErrors.warningOf(AppErrors.dailyUploadLimit),
      nextAttemptAt: DailyUploadBudget.nextUtcMidnight(),
    );
  }

  Future<AuthSessionModel> _requireSession() async {
    final session = await _authLocalDatasource.getSession();
    if (session == null) {
      throw StateError('Please sign in.');
    }

    return session;
  }

  String? _optionalText(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  String _message(Object error) {
    if (error is StateError) {
      return error.message;
    }
    return error.toString();
  }
}
