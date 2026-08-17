import 'package:equatable/equatable.dart';

import 'menu_category_entity.dart';
import 'menu_group_entity.dart';
import 'product_entity.dart';

class MenuSnapshotEntity extends Equatable {
  final int version;
  final DateTime syncedAt;
  final List<MenuGroupEntity> groups;
  final List<MenuCategoryEntity> categories;
  final List<ProductEntity> products;
  final Set<String> selectedGroupIds;
  final Map<String, double> groupSalesQuantities;

  const MenuSnapshotEntity({
    required this.version,
    required this.syncedAt,
    required this.groups,
    required this.categories,
    required this.products,
    required this.selectedGroupIds,
    required this.groupSalesQuantities,
  });

    List<MenuGroupEntity> get visibleGroups {
    final selectedGroups = selectedGroupIds.isEmpty
        ? groups
        : groups.where((group) => selectedGroupIds.contains(group.id)).toList(growable: false);

    return [...selectedGroups]..sort((first, second) {
        final salesComparison = (groupSalesQuantities[second.id] ?? 0).compareTo(groupSalesQuantities[first.id] ?? 0);
        if (salesComparison != 0) {
          return salesComparison;
        }

        return first.sortOrder.compareTo(second.sortOrder);
      });
  }

  /// Products still offered for sale (excludes local stop-sale).
  List<ProductEntity> get sellableProducts =>
      products.where((product) => !product.isStoppedSale).toList(growable: false);

  /// Locally stopped products (hidden from POS / restaurant menus).
  List<ProductEntity> get stoppedProducts =>
      products.where((product) => product.isStoppedSale).toList(growable: false);

  @override
  List<Object?> get props => [
        version,
        syncedAt,
        groups,
        categories,
        products,
        selectedGroupIds,
        groupSalesQuantities,
      ];
}
