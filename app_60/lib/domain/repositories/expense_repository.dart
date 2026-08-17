import '../../core/common/result.dart';
import '../entities/expense_entity.dart';
import '../usecases/params/create_expense_params.dart';

abstract class ExpenseRepository {
  Future<Result<ExpenseEntity>> createExpense(CreateExpenseParams params);

  Future<Result<List<ExpenseEntity>>> getExpenses({
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    int limit = 50,
    int offset = 0,
  });

  Future<Result<({int count, double total})>> getExpensesSummary({
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
  });

  Future<Result<int>> syncPendingExpenses();
}
