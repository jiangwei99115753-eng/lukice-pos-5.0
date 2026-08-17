import 'package:equatable/equatable.dart';

class DeviceProfileEntity extends Equatable {
  final String id;
  final String installId;
  final String platform;
  final String manufacturer;
  final String model;
  final String operatingSystem;
  final String appVersion;

  const DeviceProfileEntity({
    required this.id,
    required this.installId,
    required this.platform,
    required this.manufacturer,
    required this.model,
    required this.operatingSystem,
    required this.appVersion,
  });

  @override
  List<Object?> get props => [
        id,
        installId,
        platform,
        manufacturer,
        model,
        operatingSystem,
        appVersion,
      ];
}
