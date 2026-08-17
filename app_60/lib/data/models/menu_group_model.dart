import '../../domain/entities/menu_group_entity.dart';

class MenuGroupModel extends MenuGroupEntity {
  const MenuGroupModel({
    required super.id,
    required super.name,
    required super.sortOrder,
    required super.version,
    required super.updatedAt,
  });

  factory MenuGroupModel.fromJson(Map<String, dynamic> json) {
    return MenuGroupModel(
      id: json['id'] as String,
      name: json['name'] as String,
      sortOrder: _asInt(json['sortOrder']),
      version: _asInt(json['version']),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
    );
  }

  factory MenuGroupModel.fromEntity(MenuGroupEntity entity) {
    return MenuGroupModel(
      id: entity.id,
      name: entity.name,
      sortOrder: entity.sortOrder,
      version: entity.version,
      updatedAt: entity.updatedAt,
    );
  }

  Map<String, Object?> toDatabase() {
    return {
      'id': id,
      'name': name,
      'sortOrder': sortOrder,
      'version': version,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  static int _asInt(Object? value) => value is num ? value.toInt() : int.parse(value as String);
}
