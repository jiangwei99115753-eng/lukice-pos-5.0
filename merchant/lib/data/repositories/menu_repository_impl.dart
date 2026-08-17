import '../../core/common/result.dart';
import '../../core/errors/app_error_codes.dart';
import '../../core/services/menu/menu_code_prefix.dart';
import '../../core/services/menu/menu_sync_policy.dart';
import '../../domain/entities/company_menu_member_entity.dart';
import '../../domain/entities/menu_snapshot_entity.dart';
import '../../domain/repositories/menu_repository.dart';
import '../datasources/interfaces/auth_datasource.dart';
import '../datasources/interfaces/menu_datasource.dart';
import '../models/auth_session_model.dart';

class MenuRepositoryImpl implements MenuRepository {
  final MenuLocalDatasource _localDatasource;
  final MenuRemoteDatasource _remoteDatasource;
  final AuthLocalDatasource _authLocalDatasource;

  MenuRepositoryImpl({
    required MenuLocalDatasource localDatasource,
    required MenuRemoteDatasource remoteDatasource,
    required AuthLocalDatasource authLocalDatasource,
  })  : _localDatasource = localDatasource,
        _remoteDatasource = remoteDatasource,
        _authLocalDatasource = authLocalDatasource;

  @override
  Future<Result<MenuSnapshotEntity?>> loadCachedMenu() async {
    try {
      final session = await _authLocalDatasource.getSession();
      if (session == null) {
        return Result.failure('Please sign in.');
      }

      return Result.success(await _localDatasource.getMenu(session.user.id));
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<MenuSnapshotEntity>> syncMenu() async {
    Object? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final session = await _requireSession();
        final user = session.user;
        final bundle = await _remoteDatasource.fetchMenuBundle(token: session.token);

        MenuSyncPolicy.verifyMenuPermissions(
          user: user,
          serverAllowedMenuPrefixes: bundle.serverAllowedMenuPrefixes,
        );

        final remotePermitted = MenuSyncPolicy.filterForUser(
          menu: bundle.menu,
          user: user,
        );

        final local = await _localDatasource.getMenu(user.id);
        final localPermitted = local == null
            ? null
            : MenuSyncPolicy.filterForUser(menu: local, user: user);

        if (!MenuSyncPolicy.hasPermittedCatalogChanges(
          local: localPermitted,
          remotePermitted: remotePermitted,
        )) {
          return Result.success(localPermitted ?? remotePermitted);
        }

        await _localDatasource.replaceMenu(userId: user.id, menu: remotePermitted);
        final merged = await _localDatasource.getMenu(user.id);
        return Result.success(merged ?? remotePermitted);
      } catch (error) {
        lastError = error;
        final code = AppErrors.normalize(error);
        final retryable = code == AppErrors.menuScriptBusy.code ||
            code == AppErrors.tooManyRequests.code ||
            code == AppErrors.networkOrServer.code;
        if (!retryable || attempt >= 2) {
          break;
        }
        await Future<void>.delayed(Duration(milliseconds: 1500 * (attempt + 1)));
      }
    }
    return Result.failure(_message(lastError ?? 'Menu sync failed'));
  }

  @override
  Future<Result<MenuSnapshotEntity>> saveSelectedGroups(
    Set<String> groupIds, {
    String targetUserId = '',
  }) async {
    try {
      final session = await _requireSession();
      final target = targetUserId.trim();
      final applyLocal = target.isEmpty || target == session.user.id;
      // Cross-account: server validates against target user's whitelist.
      final allowedGroupIds = applyLocal
          ? groupIds.where((groupId) => MenuCodePrefix.allowsForUser(groupId, session.user)).toSet()
          : Set<String>.from(groupIds);

      // Cross-account prefs: remote only — do not overwrite this device's local selection.
      if (applyLocal) {
        await _localDatasource.saveSelectedGroups(userId: session.user.id, groupIds: allowedGroupIds);
      }

      // Local selection is source of truth for UI. Remote sync is best-effort —
      // do not block / force manual refresh when offline.
      try {
        await _remoteDatasource.saveSelectedGroups(
          token: session.token,
          groupIds: allowedGroupIds,
          targetUserId: target,
        );
      } catch (_) {
        if (!applyLocal) {
          rethrow;
        }
        // ignore upload errors; local prefs already saved
      }

      final menu = await _localDatasource.getMenu(session.user.id);
      if (menu == null) {
        return Result.failure('Local menu missing. Sync the menu first.');
      }

      return Result.success(menu);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<List<CompanyMenuMemberEntity>>> listCompanyMembers() async {
    try {
      final session = await _requireSession();
      if (!session.user.isAdminOrAccountant) {
        return Result.success(<CompanyMenuMemberEntity>[]);
      }
      final members = await _remoteDatasource.listCompanyMembers(token: session.token);
      return Result.success(members);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<MenuSnapshotEntity>> setCustomPrice({
    required String productId,
    required double? price,
  }) async {
    try {
      if (price != null && (!price.isFinite || price < 0)) {
        return Result.failure('Custom price must be a valid number ≥ 0.');
      }

      final session = await _requireSession();
      final menu = await _localDatasource.getMenu(session.user.id);
      if (menu == null || !menu.products.any((product) => product.id == productId)) {
        return Result.failure('Product not found. Sync the menu first.');
      }

      if (price == null) {
        await _localDatasource.removeCustomPrice(userId: session.user.id, productId: productId);
      } else {
        await _localDatasource.saveCustomPrice(
          userId: session.user.id,
          productId: productId,
          price: price,
        );
      }

      final updatedMenu = await _localDatasource.getMenu(session.user.id);
      if (updatedMenu == null) {
        return Result.failure('Local menu missing. Sync the menu first.');
      }

      return Result.success(updatedMenu);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<MenuSnapshotEntity>> setStoppedSale({
    required String productId,
    required bool stopped,
  }) async {
    try {
      final session = await _requireSession();
      final menu = await _localDatasource.getMenu(session.user.id);
      if (menu == null || !menu.products.any((product) => product.id == productId)) {
        return Result.failure('Product not found. Sync the menu first.');
      }

      if (stopped) {
        await _localDatasource.saveStoppedSale(
          userId: session.user.id,
          productId: productId,
        );
      } else {
        await _localDatasource.removeStoppedSale(
          userId: session.user.id,
          productId: productId,
        );
      }

      final updatedMenu = await _localDatasource.getMenu(session.user.id);
      if (updatedMenu == null) {
        return Result.failure('Local menu missing. Sync the menu first.');
      }

      return Result.success(updatedMenu);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<MenuSnapshotEntity>> setSettlementOverride({
    required String productId,
    required bool? requiresSettlement,
    String supplierName = '',
    double supplierCost = 0,
  }) async {
    try {
      if (!supplierCost.isFinite || supplierCost < 0) {
        return Result.failure('Supplier cost must be a valid number ≥ 0.');
      }

      final session = await _requireSession();
      final menu = await _localDatasource.getMenu(session.user.id);
      if (menu == null || !menu.products.any((product) => product.id == productId)) {
        return Result.failure('Product not found. Sync the menu first.');
      }

      if (requiresSettlement == null) {
        await _localDatasource.removeSettlementOverride(
          userId: session.user.id,
          productId: productId,
        );
      } else {
        await _localDatasource.saveSettlementOverride(
          userId: session.user.id,
          productId: productId,
          requiresSettlement: requiresSettlement,
          supplierName: supplierName.trim(),
          supplierCost: supplierCost,
        );
      }

      final updatedMenu = await _localDatasource.getMenu(session.user.id);
      if (updatedMenu == null) {
        return Result.failure('Local menu missing. Sync the menu first.');
      }

      return Result.success(updatedMenu);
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

  String _message(Object error) {
    if (error is StateError) {
      return error.message;
    }

    return error.toString();
  }
}
