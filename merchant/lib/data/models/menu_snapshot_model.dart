import '../../domain/entities/menu_snapshot_entity.dart';
import 'menu_category_model.dart';
import 'menu_group_model.dart';
import 'product_model.dart';

class MenuSnapshotModel extends MenuSnapshotEntity {
  const MenuSnapshotModel({
    required super.version,
    required super.syncedAt,
    required super.groups,
    required super.categories,
    required super.products,
    required super.selectedGroupIds,
    required super.groupSalesQuantities,
  });

  factory MenuSnapshotModel.fromJson(Map<String, dynamic> json) {
    final quantities = json['groupSalesQuantities'] as Map<String, dynamic>? ?? const {};

    return MenuSnapshotModel(
      version: _asInt(json['version']),
      syncedAt: DateTime.parse(json['serverTime'] as String).toUtc(),
      groups: _maps(json['groups']).map(MenuGroupModel.fromJson).toList(growable: false),
      categories: _maps(json['categories']).map(MenuCategoryModel.fromJson).toList(growable: false),
      products: _maps(json['products']).map(ProductModel.fromJson).toList(growable: false),
      selectedGroupIds: ((json['selectedGroupIds'] as List<dynamic>?) ?? const []).cast<String>().toSet(),
      groupSalesQuantities: quantities.map(
        (key, value) => MapEntry(key, value is num ? value.toDouble() : double.parse(value as String)),
      ),
    );
  }

  static List<Map<String, dynamic>> _maps(Object? value) {
    return ((value as List<dynamic>?) ?? const []).cast<Map<String, dynamic>>();
  }

  static int _asInt(Object? value) => value is num ? value.toInt() : int.parse(value as String);
}
