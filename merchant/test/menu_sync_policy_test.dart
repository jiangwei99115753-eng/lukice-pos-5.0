import 'package:flutter_test/flutter_test.dart';
import 'package:lukice_pos/core/services/menu/menu_sync_policy.dart';
import 'package:lukice_pos/data/models/menu_snapshot_model.dart';
import 'package:lukice_pos/domain/entities/app_user_entity.dart';
import 'package:lukice_pos/domain/entities/menu_category_entity.dart';
import 'package:lukice_pos/domain/entities/menu_group_entity.dart';
import 'package:lukice_pos/domain/entities/product_entity.dart';

void main() {
  const thaiUser = AppUserEntity(
    id: 'u1',
    phone: '99115753',
    displayName: 'Thai shop',
    role: UserRole.staff,
    allowedMenuPrefixes: 'l+j',
  );

  MenuSnapshotModel sampleMenu({int version = 3, Set<String> selected = const {'l', 'j'}}) {
    final t = DateTime.utc(2026, 8, 17);
    return MenuSnapshotModel(
      version: version,
      syncedAt: t,
      groups: [
        MenuGroupEntity(id: 'j', name: 'Drinks', sortOrder: 0, version: 1, updatedAt: t),
        MenuGroupEntity(id: 'l', name: 'Thai', sortOrder: 1, version: 1, updatedAt: t),
        MenuGroupEntity(id: 'p', name: 'Massage', sortOrder: 2, version: 1, updatedAt: t),
      ],
      categories: [
        MenuCategoryEntity(id: 'j1', groupId: 'j', name: 'Bev', sortOrder: 0, version: 1, updatedAt: t),
        MenuCategoryEntity(id: 'l1', groupId: 'l', name: 'Thai', sortOrder: 0, version: 1, updatedAt: t),
        MenuCategoryEntity(id: 'p1', groupId: 'p', name: 'SPA', sortOrder: 0, version: 1, updatedAt: t),
      ],
      products: [
        ProductEntity(
          id: 'j1000001',
          categoryId: 'j1',
          name: 'Water',
          price: 10000,
          sortOrder: 0,
          version: 1,
          updatedAt: t,
        ),
        ProductEntity(
          id: 'l1000001',
          categoryId: 'l1',
          name: 'Pad thai',
          price: 95000,
          sortOrder: 0,
          version: 1,
          updatedAt: t,
        ),
        ProductEntity(
          id: 'p1000001',
          categoryId: 'p1',
          name: 'Foot massage',
          price: 200000,
          sortOrder: 0,
          version: 1,
          updatedAt: t,
        ),
      ],
      selectedGroupIds: selected,
      groupSalesQuantities: const {},
    );
  }

  test('filterForUser drops massage p for l+j staff', () {
    final filtered = MenuSyncPolicy.filterForUser(menu: sampleMenu(), user: thaiUser);
    expect(filtered.groups.map((g) => g.id), ['j', 'l']);
    expect(filtered.products.map((p) => p.id), ['j1000001', 'l1000001']);
  });

  test('hasPermittedCatalogChanges false when version and catalog match', () {
    final menu = MenuSyncPolicy.filterForUser(menu: sampleMenu(), user: thaiUser);
    expect(
      MenuSyncPolicy.hasPermittedCatalogChanges(local: menu, remotePermitted: menu),
      isFalse,
    );
  });

  test('hasPermittedCatalogChanges true when remote version bumps', () {
    final local = MenuSyncPolicy.filterForUser(menu: sampleMenu(version: 3), user: thaiUser);
    final remote = MenuSyncPolicy.filterForUser(menu: sampleMenu(version: 4), user: thaiUser);
    expect(
      MenuSyncPolicy.hasPermittedCatalogChanges(local: local, remotePermitted: remote),
      isTrue,
    );
  });

  test('j1+j3 keeps parent group j without treating L1 as a grant', () {
    final t = DateTime.utc(2026, 8, 18);
    const user = AppUserEntity(
      id: 'u-j1j3',
      phone: '2023392228',
      displayName: 'Thai 5.0',
      role: UserRole.admin,
      allowedMenuPrefixes: 'j1+j3',
    );
    final menu = MenuSnapshotModel(
      version: 1,
      syncedAt: t,
      groups: [
        MenuGroupEntity(id: 'j', name: 'F&B', sortOrder: 0, version: 1, updatedAt: t),
        MenuGroupEntity(id: 'p', name: 'Massage', sortOrder: 1, version: 1, updatedAt: t),
      ],
      categories: [
        MenuCategoryEntity(id: 'j1', groupId: 'j', name: 'Drinks', sortOrder: 0, version: 1, updatedAt: t),
        MenuCategoryEntity(id: 'j2', groupId: 'j', name: 'Chinese', sortOrder: 1, version: 1, updatedAt: t),
        MenuCategoryEntity(id: 'j3', groupId: 'j', name: 'Thai', sortOrder: 2, version: 1, updatedAt: t),
        MenuCategoryEntity(id: 'p1', groupId: 'p', name: 'SPA', sortOrder: 0, version: 1, updatedAt: t),
      ],
      products: [
        ProductEntity(id: 'j1000001', categoryId: 'j1', name: 'Water', price: 1, sortOrder: 0, version: 1, updatedAt: t),
        ProductEntity(id: 'j2000001', categoryId: 'j2', name: 'Noodle', price: 1, sortOrder: 0, version: 1, updatedAt: t),
        ProductEntity(id: 'j3000001', categoryId: 'j3', name: 'Pad thai', price: 1, sortOrder: 0, version: 1, updatedAt: t),
        ProductEntity(id: 'p1000001', categoryId: 'p1', name: 'Foot', price: 1, sortOrder: 0, version: 1, updatedAt: t),
      ],
      selectedGroupIds: const {'j'},
      groupSalesQuantities: const {},
    );
    final filtered = MenuSyncPolicy.filterForUser(menu: menu, user: user);
    expect(filtered.groups.map((g) => g.id), ['j']);
    expect(filtered.categories.map((c) => c.id), ['j1', 'j3']);
    expect(filtered.products.map((p) => p.id), ['j1000001', 'j3000001']);
  });
}
