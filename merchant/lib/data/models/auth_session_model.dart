import '../../domain/entities/auth_session_entity.dart';
import '../../domain/entities/billing_snapshot_entity.dart';
import 'app_user_model.dart';
import 'device_profile_model.dart';

class AuthSessionModel extends AuthSessionEntity {
  const AuthSessionModel({
    required super.token,
    required super.user,
    required super.device,
    required super.lastValidatedAt,
    required super.expiresAt,
    required super.supportWhatsapp,
    super.merchantName,
    super.merchantPhone,
    super.companyDisplayName,
    super.companyPhone,
    super.companyId,
    super.machineNo,
    super.machineLabel,
    super.isPrimaryDevice,
    super.canDownloadFullReport,
    super.needsFullReportFeature,
    super.billing,
  });

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final machineRaw = json['machineNo'];
    int? machineNo;
    if (machineRaw is int) {
      machineNo = machineRaw;
    } else if (machineRaw != null) {
      machineNo = int.tryParse(machineRaw.toString());
    }

    var user = AppUserModel.fromJson(json['user'] as Map<String, dynamic>);
    // Session root may also carry affiliation / quota fields (attachCompanySessionFields_).
    final rootOwner = json['ownerUserId'] as String?;
    final rootJob = json['jobTitle'] as String?;
    final rootMaxDevices = (json['maxExtraDevices'] as num?)?.toInt();
    final rootMaxStaff = (json['maxExtraStaff'] as num?)?.toInt();
    if ((rootOwner != null && rootOwner.isNotEmpty && user.ownerUserId.isEmpty) ||
        (rootJob != null && rootJob.isNotEmpty && user.jobTitle.isEmpty) ||
        (rootMaxDevices != null && user.maxExtraDevices == 0) ||
        (rootMaxStaff != null && user.maxExtraStaff == 0)) {
      user = AppUserModel.fromEntity(
        user.copyWith(
          ownerUserId: (rootOwner != null && rootOwner.isNotEmpty) ? rootOwner : user.ownerUserId,
          jobTitle: (rootJob != null && rootJob.isNotEmpty) ? rootJob : user.jobTitle,
          maxExtraDevices: rootMaxDevices ?? user.maxExtraDevices,
          maxExtraStaff: rootMaxStaff ?? user.maxExtraStaff,
        ),
      );
    }

    return AuthSessionModel(
      token: json['token'] as String,
      user: user,
      device: DeviceProfileModel.fromJson(json['device'] as Map<String, dynamic>),
      lastValidatedAt: DateTime.parse(json['lastValidatedAt'] as String).toUtc(),
      expiresAt: DateTime.parse(json['expiresAt'] as String).toUtc(),
      supportWhatsapp: json['supportWhatsapp'] as String? ?? '',
      merchantName: json['merchantName'] as String? ?? '',
      merchantPhone: json['merchantPhone'] as String? ?? '',
      companyDisplayName: json['companyDisplayName'] as String? ?? '',
      companyPhone: json['companyPhone'] as String? ?? '',
      companyId: json['companyId'] as String? ?? '',
      machineNo: machineNo,
      machineLabel: json['machineLabel'] as String? ?? '',
      isPrimaryDevice: json['isPrimaryDevice'] == true ||
          json['isPrimaryDevice']?.toString().toLowerCase() == 'true',
      canDownloadFullReport: json['canDownloadFullReport'] == true ||
          json['canDownloadFullReport']?.toString().toLowerCase() == 'true',
      needsFullReportFeature: json['needsFullReportFeature'] == true ||
          json['needsFullReportFeature']?.toString().toLowerCase() == 'true',
      billing: BillingSnapshotEntity.fromJson(
        json['billing'] is Map ? Map<String, dynamic>.from(json['billing'] as Map) : null,
      ),
    );
  }

  factory AuthSessionModel.fromEntity(AuthSessionEntity entity) {
    return AuthSessionModel(
      token: entity.token,
      user: AppUserModel.fromEntity(entity.user),
      device: DeviceProfileModel.fromEntity(entity.device),
      lastValidatedAt: entity.lastValidatedAt,
      expiresAt: entity.expiresAt,
      supportWhatsapp: entity.supportWhatsapp,
      merchantName: entity.merchantName,
      merchantPhone: entity.merchantPhone,
      companyDisplayName: entity.companyDisplayName,
      companyPhone: entity.companyPhone,
      companyId: entity.companyId,
      machineNo: entity.machineNo,
      machineLabel: entity.machineLabel,
      isPrimaryDevice: entity.isPrimaryDevice,
      canDownloadFullReport: entity.canDownloadFullReport,
      needsFullReportFeature: entity.needsFullReportFeature,
      billing: entity.billing,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'user': AppUserModel.fromEntity(user).toJson(),
      'device': DeviceProfileModel.fromEntity(device).toJson(),
      'lastValidatedAt': lastValidatedAt.toUtc().toIso8601String(),
      'expiresAt': expiresAt.toUtc().toIso8601String(),
      'supportWhatsapp': supportWhatsapp,
      'merchantName': merchantName,
      'merchantPhone': merchantPhone,
      'companyDisplayName': companyDisplayName,
      'companyPhone': companyPhone,
      'companyId': companyId,
      'machineNo': machineNo,
      'machineLabel': machineLabel,
      'isPrimaryDevice': isPrimaryDevice,
      'canDownloadFullReport': canDownloadFullReport,
      'needsFullReportFeature': needsFullReportFeature,
      'ownerUserId': user.ownerUserId,
      'jobTitle': user.jobTitle,
      'billing': billing.toJson(),
    };
  }
}
