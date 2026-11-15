import '../../core/common/result.dart';
import '../../core/errors/app_error_codes.dart';
import '../../data/repositories/settlement_repository_impl.dart';
import '../../data/repositories/fx_exchange_repository.dart';
import '../entities/sync_queue_item_entity.dart';
import '../entities/sync_status_entity.dart';
import '../repositories/expense_repository.dart';
import '../repositories/menu_repository.dart';
import '../repositories/sales_repository.dart';
import '../repositories/sync_repository.dart';
import 'params/no_param.dart';
import 'usecase.dart';

class GetSyncStatusUsecase extends Usecase<Result<SyncStatusEntity>, NoParam> {
  final SyncRepository _repository;

  GetSyncStatusUsecase(this._repository);

  @override
  Future<Result<SyncStatusEntity>> call(NoParam params) {
    return _repository.getStatus();
  }
}

class ListFailedSyncItemsUsecase extends Usecase<Result<List<SyncQueueItemEntity>>, NoParam> {
  final SyncRepository _repository;

  ListFailedSyncItemsUsecase(this._repository);

  @override
  Future<Result<List<SyncQueueItemEntity>>> call(NoParam params) {
    return _repository.listFailedItems();
  }
}

class ListUnuploadedSyncItemsUsecase extends Usecase<Result<List<SyncQueueItemEntity>>, NoParam> {
  final SyncRepository _repository;

  ListUnuploadedSyncItemsUsecase(this._repository);

  @override
  Future<Result<List<SyncQueueItemEntity>>> call(NoParam params) {
    return _repository.listUnuploadedItems();
  }
}

class RetryFailedSyncItemsUsecase extends Usecase<Result<void>, NoParam> {
  final SyncRepository _repository;

  RetryFailedSyncItemsUsecase(this._repository);

  @override
  Future<Result<void>> call(NoParam params) {
    return _repository.retryFailedItems();
  }
}

class SyncAllUsecase extends Usecase<Result<SyncStatusEntity>, NoParam> {
  final SyncRepository _syncRepository;
  final SalesRepository _salesRepository;
  final ExpenseRepository _expenseRepository;
  final MenuRepository _menuRepository;
  final SettlementRepositoryImpl _settlementRepository;
  final FxExchangeRepository _fxExchangeRepository;

  SyncAllUsecase({
    required SyncRepository syncRepository,
    required SalesRepository salesRepository,
    required ExpenseRepository expenseRepository,
    required MenuRepository menuRepository,
    required SettlementRepositoryImpl settlementRepository,
    required FxExchangeRepository fxExchangeRepository,
  })  : _syncRepository = syncRepository,
        _salesRepository = salesRepository,
        _expenseRepository = expenseRepository,
        _menuRepository = menuRepository,
        _settlementRepository = settlementRepository,
        _fxExchangeRepository = fxExchangeRepository;

  @override
  Future<Result<SyncStatusEntity>> call(NoParam params) async {
    final ledgers = await SyncLedgersUsecase(
      syncRepository: _syncRepository,
      salesRepository: _salesRepository,
      expenseRepository: _expenseRepository,
      settlementRepository: _settlementRepository,
      fxExchangeRepository: _fxExchangeRepository,
    ).call(params);
    if (ledgers.isFailure) {
      return ledgers;
    }

    final menuResult = await _menuRepository.syncMenu();
    if (menuResult.isFailure) {
      return Result.failure(menuResult.error!);
    }

    await _syncRepository.markCompleted(DateTime.now());
    return _syncRepository.getStatus();
  }
}

/// Sales + expenses + settlements (no menu). Used after local writes so UI stays fast.
class SyncLedgersUsecase extends Usecase<Result<SyncStatusEntity>, NoParam> {
  final SyncRepository _syncRepository;
  final SalesRepository _salesRepository;
  final ExpenseRepository _expenseRepository;
  final SettlementRepositoryImpl _settlementRepository;
  final FxExchangeRepository _fxExchangeRepository;

  SyncLedgersUsecase({
    required SyncRepository syncRepository,
    required SalesRepository salesRepository,
    required ExpenseRepository expenseRepository,
    required SettlementRepositoryImpl settlementRepository,
    required FxExchangeRepository fxExchangeRepository,
  })  : _syncRepository = syncRepository,
        _salesRepository = salesRepository,
        _expenseRepository = expenseRepository,
        _settlementRepository = settlementRepository,
        _fxExchangeRepository = fxExchangeRepository;

  @override
  Future<Result<SyncStatusEntity>> call(NoParam params) async {
    await _syncRepository.markAttempt(DateTime.now());
    final failures = <String>[];
    var hitDailyLimit = false;

    final salesResult = await _salesRepository.syncPendingSales();
    if (salesResult.isFailure) {
      if (AppErrors.normalize(salesResult.error) == AppErrors.dailyUploadLimit.code) {
        hitDailyLimit = true;
      } else {
        failures.add(salesResult.error!);
      }
    }

    final expenseResult = await _expenseRepository.syncPendingExpenses();
    if (expenseResult.isFailure) {
      if (AppErrors.normalize(expenseResult.error) == AppErrors.dailyUploadLimit.code) {
        hitDailyLimit = true;
      } else {
        failures.add(expenseResult.error!);
      }
    }

    // After sales: the server matches settlement lines to obligations created
    // when the sale was uploaded.
    final settlementResult = await _settlementRepository.syncPendingSettlements();
    if (settlementResult.isFailure) {
      if (AppErrors.normalize(settlementResult.error) == AppErrors.dailyUploadLimit.code) {
        hitDailyLimit = true;
      } else {
        failures.add(settlementResult.error!);
      }
    }

    final fxResult = await _fxExchangeRepository.syncPending();
    if (fxResult.isFailure) {
      if (AppErrors.normalize(fxResult.error) == AppErrors.dailyUploadLimit.code) {
        hitDailyLimit = true;
      } else {
        failures.add(fxResult.error!);
      }
    }

    if (failures.isNotEmpty) {
      return Result.failure(failures.first);
    }
    if (hitDailyLimit) {
      return Result.failureCode(AppErrors.dailyUploadLimit);
    }

    return _syncRepository.getStatus();
  }
}
