import '../../core/common/result.dart';
import '../entities/company_menu_member_entity.dart';
import '../entities/menu_snapshot_entity.dart';

abstract class MenuRepository {
  Future<Result<MenuSnapshotEntity?>> loadCachedMenu();

  Future<Result<MenuSnapshotEntity>> syncMenu();

  Future<Result<MenuSnapshotEntity>> saveSelectedGroups(
    Set<String> groupIds, {
    String targetUserId = '',
  });

  Future<Result<List<CompanyMenuMemberEntity>>> listCompanyMembers();

  Future<Result<MenuSnapshotEntity>> setCustomPrice({
    required String productId,
    required double? price,
  });

  /// Local stop-sale flag for this device + logged-in user.
  Future<Result<MenuSnapshotEntity>> setStoppedSale({
    required String productId,
    required bool stopped,
  });

  /// Local override of the Menu sheet settlement columns. Passing null for
  /// [requiresSettlement] clears the override and restores the synced values.
  Future<Result<MenuSnapshotEntity>> setSettlementOverride({
    required String productId,
    required bool? requiresSettlement,
    String supplierName = '',
    double supplierCost = 0,
  });
}
