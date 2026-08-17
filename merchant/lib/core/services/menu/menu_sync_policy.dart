import '../../../data/models/menu_category_model.dart';
import '../../../data/models/menu_group_model.dart';
import '../../../data/models/menu_snapshot_model.dart';
import '../../../data/models/product_model.dart';
import '../../../domain/entities/app_user_entity.dart';
import '../../../domain/entities/menu_snapshot_entity.dart';
import 'menu_code_prefix.dart';

/// Remote getMenu payload + server-side prefix list (from GAS session user).
class RemoteMenuBundle {
  const RemoteMenuBundle({
    required this.menu,
    required this.serverAllowedMenuPrefixes,
  });

  final MenuSnapshotModel menu;
  final List<String> serverAllowedMenuPrefixes;
}

/// 1) Verify/filter by user menu permissions · 2) diff under permission · 3) skip SQLite if unchanged.
class MenuSyncPolicy {
  MenuSyncPolicy._();

  /// Session prefixes should match server (authoritative at getMenu time). Mismatch → still filter by [user].
  static bool verifyMenuPermissions({
    required AppUserEntity user,
    required List<String> serverAllowedMenuPrefixes,
  }) {
    if (user.isPosAdmin) {
      return true;
    }
    final sessionPrefixes = MenuCodePrefix.parse(user.allowedMenuPrefixes);
    if (MenuCodePrefix.hasUnrestrictedDishAccess(sessionPrefixes) ||
        MenuCodePrefix.hasUnrestrictedDishAccess(serverAllowedMenuPrefixes)) {
      return true;
    }
    if (sessionPrefixes.isEmpty && serverAllowedMenuPrefixes.isEmpty) {
      return true;
    }
    final sessionSet = sessionPrefixes.toSet()..removeWhere((p) => MenuCodePrefix.isFxMenuCode(p));
    final serverSet = serverAllowedMenuPrefixes.toSet()..removeWhere((p) => MenuCodePrefix.isFxMenuCode(p));
    return sessionSet.length == serverSet.length && sessionSet.containsAll(serverSet);
  }

  /// Drop groups/categories/products outside [user] menu prefixes (defense after GAS filter).
  static MenuSnapshotModel filterForUser({
    required MenuSnapshotEntity menu,
    required AppUserEntity user,
  }) {
    if (user.isPosAdmin) {
      return MenuSnapshotModel(
        version: menu.version,
        syncedAt: menu.syncedAt,
        groups: menu.groups,
        categories: menu.categories,
        products: menu.products,
        selectedGroupIds: menu.selectedGroupIds,
        groupSalesQuantities: menu.groupSalesQuantities,
      );
    }

    final groups = menu.groups
        .where((group) => MenuCodePrefix.allowsForUser(group.id, user))
        .map(MenuGroupModel.fromEntity)
        .toList(growable: false);
    final groupIds = groups.map((group) => group.id).toSet();

    final categories = menu.categories
        .where(
          (category) =>
              groupIds.contains(category.groupId) && MenuCodePrefix.allowsForUser(category.id, user),
        )
        .map(MenuCategoryModel.fromEntity)
        .toList(growable: false);
    final categoryIds = categories.map((category) => category.id).toSet();

    final products = menu.products
        .where(
          (product) =>
              categoryIds.contains(product.categoryId) && MenuCodePrefix.allowsForUser(product.id, user),
        )
        .map(ProductModel.fromEntity)
        .toList(growable: false);

    final selectedGroupIds = menu.selectedGroupIds.where(groupIds.contains).toSet();
    final groupSalesQuantities = {
      for (final entry in menu.groupSalesQuantities.entries)
        if (groupIds.contains(entry.key)) entry.key: entry.value,
    };

    return MenuSnapshotModel(
      version: menu.version,
      syncedAt: menu.syncedAt,
      groups: groups,
      categories: categories,
      products: products,
      selectedGroupIds: selectedGroupIds,
      groupSalesQuantities: groupSalesQuantities,
    );
  }

  /// True when permitted catalog differs — triggers SQLite overlay merge.
  static bool hasPermittedCatalogChanges({
    required MenuSnapshotEntity? local,
    required MenuSnapshotEntity remotePermitted,
  }) {
    if (local == null) {
      return true;
    }
    return catalogSignature(local) != catalogSignature(remotePermitted);
  }

  static String catalogSignature(MenuSnapshotEntity menu) {
    final buf = StringBuffer()
      ..write('v${menu.version}|')
      ..write('sel:${_sortedJoin(menu.selectedGroupIds)}|');

    final groups = [...menu.groups]..sort((a, b) => a.id.compareTo(b.id));
    for (final group in groups) {
      buf.write('g:${group.id}:${group.sortOrder};');
    }

    final categories = [...menu.categories]..sort((a, b) => a.id.compareTo(b.id));
    for (final category in categories) {
      buf.write('c:${category.id}:${category.groupId}:${category.sortOrder};');
    }

    final products = [...menu.products]..sort((a, b) => a.id.compareTo(b.id));
    for (final product in products) {
      buf
        ..write('p:${product.id}:')
        ..write('${product.price}:')
        ..write('${product.version}:')
        ..write('${product.sortOrder}:')
        ..write('${product.name};');
    }

    return buf.toString();
  }

  static String _sortedJoin(Set<String> values) {
    final list = values.toList(growable: false)..sort();
    return list.join(',');
  }
}
