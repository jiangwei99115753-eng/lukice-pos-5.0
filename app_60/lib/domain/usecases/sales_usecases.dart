import '../../core/common/result.dart';
import '../entities/expense_entity.dart';
import '../entities/sale_entity.dart';
import '../repositories/expense_repository.dart';
import '../repositories/sales_repository.dart';
import 'params/create_expense_params.dart';
import 'params/create_sale_params.dart';
import 'params/ledger_query_params.dart';
import 'params/no_param.dart';
import 'params/refund_sale_params.dart';
import 'usecase.dart';

class CreateSaleUsecase extends Usecase<Result<SaleEntity>, CreateSaleParams> {
  final SalesRepository _repository;

  CreateSaleUsecase(this._repository);

  @override
  Future<Result<SaleEntity>> call(CreateSaleParams params) {
    return _repository.createSale(params);
  }
}

class SyncPendingSalesUsecase extends Usecase<Result<int>, NoParam> {
  final SalesRepository _repository;

  SyncPendingSalesUsecase(this._repository);

  @override
  Future<Result<int>> call(NoParam params) {
    return _repository.syncPendingSales();
  }
}

class GetTransactionsUsecase extends Usecase<Result<List<SaleEntity>>, LedgerQueryParams> {
  final SalesRepository _repository;

  GetTransactionsUsecase(this._repository);

  @override
  Future<Result<List<SaleEntity>>> call(LedgerQueryParams params) {
    return _repository.getTransactions(
      rangeStart: params.rangeStart,
      rangeEndExclusive: params.rangeEndExclusive,
      limit: params.limit,
      offset: params.offset,
    );
  }
}

class FindRefundedSaleIdsUsecase extends Usecase<Result<Set<String>>, List<String>> {
  final SalesRepository _repository;

  FindRefundedSaleIdsUsecase(this._repository);

  @override
  Future<Result<Set<String>>> call(List<String> params) {
    return _repository.findRefundedOriginalSaleIds(params);
  }
}

class RefundSaleUsecase extends Usecase<Result<SaleEntity>, RefundSaleParams> {
  final SalesRepository _repository;

  RefundSaleUsecase(this._repository);

  @override
  Future<Result<SaleEntity>> call(RefundSaleParams params) {
    return _repository.refundSale(params);
  }
}
