import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/common/result.dart';
import '../../core/config/app_config.dart';
import '../../core/config/sync_policy.dart';
import '../../core/errors/app_error_codes.dart';
import '../../core/services/sales/sale_pricing_service.dart';
import '../../core/services/sync/daily_upload_budget.dart';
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
      var syncedCount = 0;
      for (final expense in pendingExpenses) {
        if (budget.isExhausted) {
          await _localDatasource.markFailed(
            expenseId: expense.id,
            error: AppErrors.warningOf(AppErrors.dailyUploadLimit),
            nextAttemptAt: DailyUploadBudget.nextUtcMidnight(),
          );
          return Result.failureCode(AppErrors.dailyUploadLimit);
        }
        try {
          final uploadedAt = await _remoteDatasource.uploadExpense(token: session.token, expense: expense);
          await _localDatasource.markSynced(expenseId: expense.id, uploadedAt: uploadedAt);
          await budget.recordSuccess();
          syncedCount += 1;
        } catch (error) {
          final code = AppErrors.normalize(error);
          await _localDatasource.markFailed(
            expenseId: expense.id,
            error: AppErrors.warningFrom(error),
            nextAttemptAt: code == AppErrors.dailyUploadLimit.code
                ? DailyUploadBudget.nextUtcMidnight()
                : null,
          );
          if (code == AppErrors.dailyUploadLimit.code) {
            return Result.failureCode(AppErrors.dailyUploadLimit);
          }
        }
      }

      return Result.success(syncedCount);
    } catch (error) {
      return Result.failure(_message(error));
    }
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
