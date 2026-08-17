import '../../domain/entities/printer_profile_entity.dart';

class PrinterProfileModel extends PrinterProfileEntity {
  const PrinterProfileModel({
    required super.id,
    required super.name,
    required super.connectionKind,
    required super.paperWidth,
    super.address,
    super.port,
    super.serviceUuid,
    super.characteristicUuid,
  });

  factory PrinterProfileModel.fromEntity(PrinterProfileEntity entity) {
    return PrinterProfileModel(
      id: entity.id,
      name: entity.name,
      connectionKind: entity.connectionKind,
      paperWidth: entity.paperWidth,
      address: entity.address,
      port: entity.port,
      serviceUuid: entity.serviceUuid,
      characteristicUuid: entity.characteristicUuid,
    );
  }

  factory PrinterProfileModel.fromJson(Map<String, dynamic> json) {
    return PrinterProfileModel(
      id: json['id'] as String,
      name: json['name'] as String,
      connectionKind: PrinterConnectionKind.values.byName(json['connectionKind'] as String),
      paperWidth: PrinterPaperWidth.values.byName(json['paperWidth'] as String),
      address: json['address'] as String?,
      port: json['port'] as int?,
      serviceUuid: json['serviceUuid'] as String?,
      characteristicUuid: json['characteristicUuid'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'connectionKind': connectionKind.name,
      'paperWidth': paperWidth.name,
      'address': address,
      'port': port,
      'serviceUuid': serviceUuid,
      'characteristicUuid': characteristicUuid,
    };
  }

  PrinterProfileEntity toEntity() {
    return PrinterProfileEntity(
      id: id,
      name: name,
      connectionKind: connectionKind,
      paperWidth: paperWidth,
      address: address,
      port: port,
      serviceUuid: serviceUuid,
      characteristicUuid: characteristicUuid,
    );
  }
}
