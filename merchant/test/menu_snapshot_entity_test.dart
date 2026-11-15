import 'package:flutter_test/flutter_test.dart';

import 'package:lukice_pos/domain/entities/menu_snapshot_entity.dart';
import 'package:lukice_pos/domain/entities/menu_group_entity.dart';

void main() {
  final updatedAt = DateTime.utc(2026, 7, 30);
  final groups = [
    MenuGroupEntity(id: 'boat', name: '船票', sortOrder: 1, version: 1, updatedAt: updatedAt),
    MenuGroupEntity(id: 'tour', name: '一日游', sortOrder: 2, version: 1, updatedAt: updatedAt),
    MenuGroupEntity(id: 'show', name: '表演', sortOrder: 3, version: 1, updatedAt: updatedAt),
  ];

  test('visible groups ignore device selection and sort by sales then sheet order', () {
    final snapshot = MenuSnapshotEntity(
      version: 1,
      syncedAt: updatedAt,
      groups: groups,
      categories: const [],
      products: const [],
      selectedGroupIds: const {'boat', 'tour'},
      groupSalesQuantities: const {'boat': 3, 'tour': 8},
    );

    expect(snapshot.visibleGroups.map((group) => group.id), ['tour', 'boat', 'show']);
  });

  test('empty user selection displays all groups using sheet order', () {
    final snapshot = MenuSnapshotEntity(
      version: 1,
      syncedAt: updatedAt,
      groups: groups,
      categories: const [],
      products: const [],
      selectedGroupIds: const {},
      groupSalesQuantities: const {},
    );

    expect(snapshot.visibleGroups.map((group) => group.id), ['boat', 'tour', 'show']);
  });
}
