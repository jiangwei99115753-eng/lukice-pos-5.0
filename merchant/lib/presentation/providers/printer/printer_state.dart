import '../../../domain/entities/printer_profile_entity.dart';

class PrinterState {
  final bool isScanning;
  final bool isConnecting;
  final bool isPrinting;
  final List<PrinterProfileEntity> printers;
  final PrinterProfileEntity? frontPrinter;
  final PrinterProfileEntity? kitchenPrinter;
  final String? error;

  const PrinterState({
    this.isScanning = false,
    this.isConnecting = false,
    this.isPrinting = false,
    this.printers = const [],
    this.frontPrinter,
    this.kitchenPrinter,
    this.error,
  });

  /// Backward-compatible alias for [frontPrinter].
  PrinterProfileEntity? get selectedPrinter => frontPrinter;

  PrinterState copyWith({
    bool? isScanning,
    bool? isConnecting,
    bool? isPrinting,
    List<PrinterProfileEntity>? printers,
    PrinterProfileEntity? frontPrinter,
    PrinterProfileEntity? kitchenPrinter,
    String? error,
    bool clearError = false,
    bool clearFrontPrinter = false,
    bool clearKitchenPrinter = false,
  }) {
    return PrinterState(
      isScanning: isScanning ?? this.isScanning,
      isConnecting: isConnecting ?? this.isConnecting,
      isPrinting: isPrinting ?? this.isPrinting,
      printers: printers ?? this.printers,
      frontPrinter: clearFrontPrinter ? null : frontPrinter ?? this.frontPrinter,
      kitchenPrinter: clearKitchenPrinter ? null : kitchenPrinter ?? this.kitchenPrinter,
      error: clearError ? null : error ?? this.error,
    );
  }
}
