import 'package:equatable/equatable.dart';

enum DeviceApprovalStatus {
  pending,
  approved,
  rejected,
  revoked;

  static DeviceApprovalStatus fromJson(String value) {
    return switch (value) {
      'approved' => DeviceApprovalStatus.approved,
      'rejected' => DeviceApprovalStatus.rejected,
      'revoked' => DeviceApprovalStatus.revoked,
      _ => DeviceApprovalStatus.pending,
    };
  }
}

class DeviceRegistrationEntity extends Equatable {
  final String registrationId;
  final String phone;
  final String deviceId;
  final DeviceApprovalStatus status;
  final String? message;

  const DeviceRegistrationEntity({
    required this.registrationId,
    required this.phone,
    required this.deviceId,
    required this.status,
    this.message,
  });

  @override
  List<Object?> get props => [registrationId, phone, deviceId, status, message];
}
