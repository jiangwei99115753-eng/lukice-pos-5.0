import 'package:equatable/equatable.dart';

class MenuGroupEntity extends Equatable {
  final String id;
  final String name;
  final int sortOrder;
  final int version;
  final DateTime updatedAt;

  const MenuGroupEntity({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.version,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [id, name, sortOrder, version, updatedAt];
}
