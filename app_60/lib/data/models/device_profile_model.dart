import '../../domain/entities/device_profile_entity.dart';

class DeviceProfileModel extends DeviceProfileEntity {
  const DeviceProfileModel({
    required super.id,
    required super.installId,
    required super.platform,
    required super.manufacturer,
    required super.model,
    required super.operatingSystem,
    required super.appVersion,
  });

  factory DeviceProfileModel.fromJson(Map<String, dynamic> json) {
    return DeviceProfileModel(
      id: json['id'] as String,
      installId: json['installId'] as String,
      platform: json['platform'] as String,
      manufacturer: json['manufacturer'] as String? ?? 'Unknown',
      model: json['model'] as String? ?? 'Unknown',
      operatingSystem: json['operatingSystem'] as String? ?? 'Unknown',
      appVersion: json['appVersion'] as String? ?? 'Unknown',
    );
  }

  factory DeviceProfileModel.fromEntity(DeviceProfileEntity entity) {
    return DeviceProfileModel(
      id: entity.id,
      installId: entity.installId,
      platform: entity.platform,
      manufacturer: entity.manufacturer,
      model: entity.model,
      operatingSystem: entity.operatingSystem,
      appVersion: entity.appVersion,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'installId': installId,
      'platform': platform,
      'manufacturer': manufacturer,
      'model': model,
      'operatingSystem': operatingSystem,
      'appVersion': appVersion,
    };
  }
}
