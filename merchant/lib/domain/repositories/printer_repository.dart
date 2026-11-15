import '../../core/common/result.dart';
import '../entities/fx_exchange_entity.dart';
import '../entities/printer_profile_entity.dart';
import '../entities/sale_entity.dart';

abstract class PrinterRepository {
  /// Front (receipt) printer. Alias of [frontPrinter] for backward compatibility.
  PrinterProfileEntity? get selectedPrinter;

  PrinterProfileEntity? get frontPrinter;

  PrinterProfileEntity? get kitchenPrinter;

  Future<Result<bool>> isBuiltInPrinterAvailable();

  /// On Android, default to built-in thermal as front if no front printer is set.
  Future<Result<void>> ensureDefaultBuiltInPrinter();

  Future<Result<List<PrinterProfileEntity>>> scanPrinters();

  /// Assign [printer] to a station. Same physical printer cannot hold both roles.
  Future<Result<void>> setStationPrinter(
    PrinterStationRole role,
    PrinterProfileEntity printer,
  );

  Future<Result<void>> clearStationPrinter(PrinterStationRole role);

  /// Backward-compatible: sets the front printer.
  Future<Result<void>> selectPrinter(PrinterProfileEntity printer);

  /// Backward-compatible: clears the front printer.
  Future<Result<void>> clearSelectedPrinter();

  /// Print sale receipt on the front printer.
  Future<Result<void>> printSale(SaleEntity sale);

  /// Print FX exchange / FX refund receipt on the front printer.
  Future<Result<void>> printFxExchange(FxExchangeEntity exchange);

  /// Print arbitrary plain-text receipt (e.g. billing recharge) on front printer.
  Future<Result<void>> printPlainText(String text);

  /// Print kitchen ticket. Requires a configured kitchen printer.
  Future<Result<void>> printKitchenTicket({
    required String tableName,
    required List<({String name, double quantity, String? note})> items,
    DateTime? printedAt,
  });

  /// Test print on the front printer.
  Future<Result<void>> testPrint();

  /// Test print for a specific station.
  Future<Result<void>> testPrintFor(PrinterStationRole role);

  Future<void> dispose();
}
