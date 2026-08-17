import 'package:equatable/equatable.dart';

import 'app_user_entity.dart';
import 'billing_snapshot_entity.dart';
import 'device_profile_entity.dart';

class AuthSessionEntity extends Equatable {
  final String token;
  final AppUserEntity user;
  final DeviceProfileEntity device;
  final DateTime lastValidatedAt;
  final DateTime expiresAt;
  final String supportWhatsapp;
  /// Ticket office / hotel name from Google AdminConfig (cached at login).
  final String merchantName;
  /// Merchant contact phone from Google AdminConfig (cached at login).
  final String merchantPhone;
  /// Company display (owner account) for receipts / reports.
  final String companyDisplayName;
  final String companyPhone;
  final String companyId;
  final int? machineNo;
  final String machineLabel;
  final bool isPrimaryDevice;
  final bool canDownloadFullReport;
  /// True when company has multi-account or this account has multi-device.
  final bool needsFullReportFeature;
  /// Subscription snapshot from server (login / validateSession).
  final BillingSnapshotEntity billing;

  const AuthSessionEntity({
    required this.token,
    required this.user,
    required this.device,
    required this.lastValidatedAt,
    required this.expiresAt,
    required this.supportWhatsapp,
    this.merchantName = '',
    this.merchantPhone = '',
    this.companyDisplayName = '',
    this.companyPhone = '',
    this.companyId = '',
    this.machineNo,
    this.machineLabel = '',
    this.isPrimaryDevice = false,
    this.canDownloadFullReport = false,
    this.needsFullReportFeature = false,
    this.billing = const BillingSnapshotEntity(),
  });

  bool get isExpired => DateTime.now().toUtc().isAfter(expiresAt.toUtc());

  bool get hasClockRollback {
    const tolerance = Duration(minutes: 5);
    return DateTime.now().toUtc().add(tolerance).isBefore(lastValidatedAt.toUtc());
  }

  /// Local dual billing gate for UI (expiry + session clock rollback).
  /// Persisted time-anchor check runs in [BillingLocalGuard] on restore/sign-in.
  bool get blocksPosFeatures {
    if (hasClockRollback) {
      return true;
    }
    return billing.isExpiredHard;
  }

  /// Multi-shop/device company exists, but this session cannot download full report.
  bool get showFullReportPrimaryHint =>
      needsFullReportFeature && !canDownloadFullReport;

  AuthSessionEntity copyWith({
    String? token,
    AppUserEntity? user,
    DeviceProfileEntity? device,
    DateTime? lastValidatedAt,
    DateTime? expiresAt,
    String? supportWhatsapp,
    String? merchantName,
    String? merchantPhone,
    String? companyDisplayName,
    String? companyPhone,
    String? companyId,
    int? machineNo,
    String? machineLabel,
    bool? isPrimaryDevice,
    bool? canDownloadFullReport,
    bool? needsFullReportFeature,
    BillingSnapshotEntity? billing,
  }) {
    return AuthSessionEntity(
      token: token ?? this.token,
      user: user ?? this.user,
      device: device ?? this.device,
      lastValidatedAt: lastValidatedAt ?? this.lastValidatedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      supportWhatsapp: supportWhatsapp ?? this.supportWhatsapp,
      merchantName: merchantName ?? this.merchantName,
      merchantPhone: merchantPhone ?? this.merchantPhone,
      companyDisplayName: companyDisplayName ?? this.companyDisplayName,
      companyPhone: companyPhone ?? this.companyPhone,
      companyId: companyId ?? this.companyId,
      machineNo: machineNo ?? this.machineNo,
      machineLabel: machineLabel ?? this.machineLabel,
      isPrimaryDevice: isPrimaryDevice ?? this.isPrimaryDevice,
      canDownloadFullReport: canDownloadFullReport ?? this.canDownloadFullReport,
      needsFullReportFeature: needsFullReportFeature ?? this.needsFullReportFeature,
      billing: billing ?? this.billing,
    );
  }

  @override
  List<Object?> get props => [
        token,
        user,
        device,
        lastValidatedAt,
        expiresAt,
        supportWhatsapp,
        merchantName,
        merchantPhone,
        companyDisplayName,
        companyPhone,
        companyId,
        machineNo,
        machineLabel,
        isPrimaryDevice,
        canDownloadFullReport,
        needsFullReportFeature,
        billing,
      ];
}
