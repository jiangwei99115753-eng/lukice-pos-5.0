import '../../../core/services/menu/menu_sync_policy.dart';
import '../../../domain/entities/company_menu_member_entity.dart';
import '../../models/menu_snapshot_model.dart';

abstract class MenuLocalDatasource {
  Future<MenuSnapshotModel?> getMenu(String userId);

  /// Merge remote catalog into SQLite: upsert by id, drop rows absent from [menu],
  /// keep local price / stop-sale / settlement overrides when product id remains.
  Future<void> replaceMenu({
    required String userId,
    required MenuSnapshotModel menu,
  });

  Future<void> saveSelectedGroups({
    required String userId,
    required Set<String> groupIds,
  });

  Future<void> saveCustomPrice({
    required String userId,
    required String productId,
    required double price,
  });

  Future<void> removeCustomPrice({
    required String userId,
    required String productId,
  });

  Future<void> saveStoppedSale({
    required String userId,
    required String productId,
  });

  Future<void> removeStoppedSale({
    required String userId,
    required String productId,
  });

  Future<void> saveSettlementOverride({
    required String userId,
    required String productId,
    required bool requiresSettlement,
    required String supplierName,
    required double supplierCost,
  });

  Future<void> removeSettlementOverride({
    required String userId,
    required String productId,
  });
}

abstract class MenuRemoteDatasource {
  Future<MenuSnapshotModel> getMenu({
    required String token,
  });

  /// getMenu payload (Sheet already filtered). Prefixes are informational.
  Future<RemoteMenuBundle> fetchMenuBundle({
    required String token,
  });

  Future<void> saveSelectedGroups({
    required String token,
    required Set<String> groupIds,
    String targetUserId = '',
  });

  /// Admin / 会计 only — company accounts for cross-account menu prefs.
  Future<List<CompanyMenuMemberEntity>> listCompanyMembers({
    required String token,
  });
}
