import 'package:equatable/equatable.dart';

class MenuCategoryEntity extends Equatable {
  final String id;
  final String groupId;
  final String name;
  final int sortOrder;
  final int version;
  final DateTime updatedAt;

  const MenuCategoryEntity({
    required this.id,
    required this.groupId,
    required this.name,
    required this.sortOrder,
    required this.version,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [id, groupId, name, sortOrder, version, updatedAt];
}
