import '../../domain/entities/menu_category_entity.dart';

class MenuCategoryModel extends MenuCategoryEntity {
  const MenuCategoryModel({
    required super.id,
    required super.groupId,
    required super.name,
    required super.sortOrder,
    required super.version,
    required super.updatedAt,
  });

  factory MenuCategoryModel.fromJson(Map<String, dynamic> json) {
    return MenuCategoryModel(
      id: json['id'] as String,
      groupId: json['groupId'] as String,
      name: json['name'] as String,
      sortOrder: _asInt(json['sortOrder']),
      version: _asInt(json['version']),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
    );
  }

  factory MenuCategoryModel.fromEntity(MenuCategoryEntity entity) {
    return MenuCategoryModel(
      id: entity.id,
      groupId: entity.groupId,
      name: entity.name,
      sortOrder: entity.sortOrder,
      version: entity.version,
      updatedAt: entity.updatedAt,
    );
  }

  Map<String, Object?> toDatabase() {
    return {
      'id': id,
      'groupId': groupId,
      'name': name,
      'sortOrder': sortOrder,
      'version': version,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  static int _asInt(Object? value) => value is num ? value.toInt() : int.parse(value as String);
}
