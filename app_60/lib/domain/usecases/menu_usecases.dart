import '../../core/common/result.dart';
import '../entities/menu_snapshot_entity.dart';
import '../repositories/menu_repository.dart';
import 'params/no_param.dart';
import 'params/save_menu_preferences_params.dart';
import 'params/set_custom_price_params.dart';
import 'usecase.dart';

class LoadCachedMenuUsecase extends Usecase<Result<MenuSnapshotEntity?>, NoParam> {
  final MenuRepository _repository;

  LoadCachedMenuUsecase(this._repository);

  @override
  Future<Result<MenuSnapshotEntity?>> call(NoParam params) {
    return _repository.loadCachedMenu();
  }
}

class SyncMenuUsecase extends Usecase<Result<MenuSnapshotEntity>, NoParam> {
  final MenuRepository _repository;

  SyncMenuUsecase(this._repository);

  @override
  Future<Result<MenuSnapshotEntity>> call(NoParam params) {
    return _repository.syncMenu();
  }
}

class SaveMenuPreferencesUsecase extends Usecase<Result<MenuSnapshotEntity>, SaveMenuPreferencesParams> {
  final MenuRepository _repository;

  SaveMenuPreferencesUsecase(this._repository);

  @override
  Future<Result<MenuSnapshotEntity>> call(SaveMenuPreferencesParams params) {
    return _repository.saveSelectedGroups(
      params.groupIds,
      targetUserId: params.targetUserId,
    );
  }
}

class SetCustomPriceUsecase extends Usecase<Result<MenuSnapshotEntity>, SetCustomPriceParams> {
  final MenuRepository _repository;

  SetCustomPriceUsecase(this._repository);

  @override
  Future<Result<MenuSnapshotEntity>> call(SetCustomPriceParams params) {
    return _repository.setCustomPrice(
      productId: params.productId,
      price: params.price,
    );
  }
}
