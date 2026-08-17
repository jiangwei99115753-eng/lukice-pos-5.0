import 'package:equatable/equatable.dart';

enum PrinterConnectionKind { builtIn, network, bluetooth, ble, usb }

enum PrinterPaperWidth { mm58, mm72, mm80 }

/// Station assignment for a printer profile (front receipt vs kitchen ticket).
enum PrinterStationRole { front, kitchen }

class PrinterProfileEntity extends Equatable {
  final String id;
  final String name;
  final PrinterConnectionKind connectionKind;
  final PrinterPaperWidth paperWidth;
  final String? address;
  final int? port;
  final String? serviceUuid;
  final String? characteristicUuid;

  const PrinterProfileEntity({
    required this.id,
    required this.name,
    required this.connectionKind,
    required this.paperWidth,
    this.address,
    this.port,
    this.serviceUuid,
    this.characteristicUuid,
  });

  bool get isBuiltIn => connectionKind == PrinterConnectionKind.builtIn;

  @override
  List<Object?> get props => [
        id,
        name,
        connectionKind,
        paperWidth,
        address,
        port,
        serviceUuid,
        characteristicUuid,
      ];
}
