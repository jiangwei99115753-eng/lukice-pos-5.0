import '../../domain/entities/device_registration_entity.dart';

class DeviceRegistrationModel extends DeviceRegistrationEntity {
  const DeviceRegistrationModel({
    required super.registrationId,
    required super.phone,
    required super.deviceId,
    required super.status,
    super.message,
  });

  factory DeviceRegistrationModel.fromJson(Map<String, dynamic> json) {
    return DeviceRegistrationModel(
      registrationId: json['registrationId'] as String,
      phone: json['phone'] as String,
      deviceId: json['deviceId'] as String,
      status: DeviceApprovalStatus.fromJson(json['status'] as String? ?? 'pending'),
      message: json['message'] as String?,
    );
  }

  factory DeviceRegistrationModel.fromEntity(DeviceRegistrationEntity entity) {
    return DeviceRegistrationModel(
      registrationId: entity.registrationId,
      phone: entity.phone,
      deviceId: entity.deviceId,
      status: entity.status,
      message: entity.message,
    );
  }
}
