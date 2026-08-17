import '../../domain/entities/app_user_entity.dart';

class AppUserModel extends AppUserEntity {
  const AppUserModel({
    required super.id,
    required super.phone,
    required super.displayName,
    required super.role,
    super.allowedMenuPrefixes = '',
    super.posMode = PosMode.retail,
    super.ownerUserId = '',
    super.jobTitle = '',
    super.maxExtraDevices = 0,
    super.maxExtraStaff = 0,
    super.canSupplier = false,
    super.dispatchKind = 'none',
    super.dispatchCap = 1,
    super.allowMerchantCancel = false,
    super.printEnabled = true,
    super.companyName = '',
  });

  factory AppUserModel.fromJson(Map<String, dynamic> json) {
    return AppUserModel(
      id: json['id'] as String,
      phone: json['phone'] as String,
      displayName: json['displayName'] as String? ?? json['phone'] as String,
      role: UserRole.fromJson(json['role'] as String? ?? 'staff'),
      allowedMenuPrefixes: (json['allowedMenuPrefixes'] as String?)?.trim() ?? '',
      posMode: PosMode.fromJson(json['posMode'] as String?),
      ownerUserId: json['ownerUserId'] as String? ?? '',
      jobTitle: json['jobTitle'] as String? ?? '',
      maxExtraDevices: (json['maxExtraDevices'] as num?)?.toInt() ?? 0,
      maxExtraStaff: (json['maxExtraStaff'] as num?)?.toInt() ?? 0,
      canSupplier: json['canSupplier'] == true,
      dispatchKind: json['dispatchKind'] as String? ?? 'none',
      dispatchCap: (json['dispatchCap'] as num?)?.toInt() ?? 1,
      allowMerchantCancel: json['allowMerchantCancel'] == true,
      printEnabled: json['printEnabled'] != false,
      companyName: json['companyName'] as String? ?? '',
    );
  }

  factory AppUserModel.fromEntity(AppUserEntity entity) {
    return AppUserModel(
      id: entity.id,
      phone: entity.phone,
      displayName: entity.displayName,
      role: entity.role,
      allowedMenuPrefixes: entity.allowedMenuPrefixes,
      posMode: entity.posMode,
      ownerUserId: entity.ownerUserId,
      jobTitle: entity.jobTitle,
      maxExtraDevices: entity.maxExtraDevices,
      maxExtraStaff: entity.maxExtraStaff,
      canSupplier: entity.canSupplier,
      dispatchKind: entity.dispatchKind,
      dispatchCap: entity.dispatchCap,
      allowMerchantCancel: entity.allowMerchantCancel,
      printEnabled: entity.printEnabled,
      companyName: entity.companyName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone': phone,
      'displayName': displayName,
      'role': role.jsonValue,
      'allowedMenuPrefixes': allowedMenuPrefixes,
      'posMode': posMode.jsonValue,
      'ownerUserId': ownerUserId,
      'jobTitle': jobTitle,
      'maxExtraDevices': maxExtraDevices,
      'maxExtraStaff': maxExtraStaff,
      'canSupplier': canSupplier,
      'dispatchKind': dispatchKind,
      'dispatchCap': dispatchCap,
      'allowMerchantCancel': allowMerchantCancel,
      'printEnabled': printEnabled,
      'companyName': companyName,
    };
  }
}
