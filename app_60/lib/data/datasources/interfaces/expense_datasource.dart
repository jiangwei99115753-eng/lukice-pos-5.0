import '../../models/expense_model.dart';

abstract class ExpenseLocalDatasource {
  Future<ExpenseModel> createExpense(ExpenseModel expense);

  Future<List<ExpenseModel>> getExpenses({
    required String userId,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
    int limit = 50,
    int offset = 0,
  });

  Future<({int count, double total})> getExpensesSummary({
    required String userId,
    DateTime? rangeStart,
    DateTime? rangeEndExclusive,
  });

  Future<List<ExpenseModel>> getPendingExpenses({
    required String userId,
    int limit = 20,
  });

  Future<void> markSynced({
    required String expenseId,
    required DateTime uploadedAt,
  });

  Future<void> markFailed({
    required String expenseId,
    required String error,
    DateTime? nextAttemptAt,
  });
}

abstract class ExpenseRemoteDatasource {
  Future<DateTime> uploadExpense({
    required String token,
    required ExpenseModel expense,
  });
}
