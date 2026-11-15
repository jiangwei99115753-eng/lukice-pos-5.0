import '../../domain/entities/technician_entity.dart';

class TechnicianModel extends TechnicianEntity {
  const TechnicianModel({
    required super.id,
    required super.techNo,
    required super.name,
    super.phone,
    super.commissionMode,
    super.rateValue,
    super.isActive,
    required super.createdAt,
  });

  factory TechnicianModel.fromEntity(TechnicianEntity entity) {
    return TechnicianModel(
      id: entity.id,
      techNo: entity.techNo,
      name: entity.name,
      phone: entity.phone,
      commissionMode: entity.commissionMode,
      rateValue: entity.rateValue,
      isActive: entity.isActive,
      createdAt: entity.createdAt,
    );
  }

  factory TechnicianModel.fromJson(Map<String, dynamic> json) {
    return TechnicianModel(
      id: json['id'] as String,
      techNo: json['techNo'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String?,
      commissionMode: CommissionMode.fromJson(json['commissionMode'] as String?),
      rateValue: (json['rateValue'] as num?)?.toDouble(),
      isActive: (json['isActive'] as int? ?? 1) == 1,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'techNo': techNo,
      'name': name,
      'phone': phone,
      'commissionMode': commissionMode.jsonValue,
      'rateValue': rateValue,
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
