import '../../core/common/result.dart';
import '../entities/expense_entity.dart';
import '../repositories/expense_repository.dart';
import 'params/create_expense_params.dart';
import 'params/ledger_query_params.dart';
import 'params/no_param.dart';
import 'usecase.dart';

class CreateExpenseUsecase extends Usecase<Result<ExpenseEntity>, CreateExpenseParams> {
  final ExpenseRepository _repository;

  CreateExpenseUsecase(this._repository);

  @override
  Future<Result<ExpenseEntity>> call(CreateExpenseParams params) {
    return _repository.createExpense(params);
  }
}

class GetExpensesUsecase extends Usecase<Result<List<ExpenseEntity>>, LedgerQueryParams> {
  final ExpenseRepository _repository;

  GetExpensesUsecase(this._repository);

  @override
  Future<Result<List<ExpenseEntity>>> call(LedgerQueryParams params) {
    return _repository.getExpenses(
      rangeStart: params.rangeStart,
      rangeEndExclusive: params.rangeEndExclusive,
      limit: params.limit,
      offset: params.offset,
    );
  }
}

class GetExpensesSummaryUsecase extends Usecase<Result<({int count, double total})>, LedgerQueryParams> {
  final ExpenseRepository _repository;

  GetExpensesSummaryUsecase(this._repository);

  @override
  Future<Result<({int count, double total})>> call(LedgerQueryParams params) {
    return _repository.getExpensesSummary(
      rangeStart: params.rangeStart,
      rangeEndExclusive: params.rangeEndExclusive,
    );
  }
}

class SyncPendingExpensesUsecase extends Usecase<Result<int>, NoParam> {
  final ExpenseRepository _repository;

  SyncPendingExpensesUsecase(this._repository);

  @override
  Future<Result<int>> call(NoParam params) {
    return _repository.syncPendingExpenses();
  }
}
