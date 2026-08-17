import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../domain/entities/printer_profile_entity.dart';
import '../../../domain/usecases/params/no_param.dart';
import '../../../domain/usecases/printer_usecases.dart';
import 'printer_state.dart';

final printerNotifierProvider = AutoDisposeNotifierProvider<PrinterNotifier, PrinterState>(PrinterNotifier.new);

class PrinterNotifier extends AutoDisposeNotifier<PrinterState> {
  @override
  PrinterState build() {
    final repository = ref.read(printerRepositoryProvider);
    Future.microtask(() async {
      await repository.ensureDefaultBuiltInPrinter();
      try {
        state = state.copyWith(
          frontPrinter: repository.frontPrinter,
          kitchenPrinter: repository.kitchenPrinter,
        );
        await scan();
      } catch (_) {
        // Ignore if notifier is disposed
      }
    });

    return PrinterState(
      frontPrinter: repository.frontPrinter,
      kitchenPrinter: repository.kitchenPrinter,
    );
  }

  void _syncStations() {
    final repository = ref.read(printerRepositoryProvider);
    state = state.copyWith(
      frontPrinter: repository.frontPrinter,
      kitchenPrinter: repository.kitchenPrinter,
      clearFrontPrinter: repository.frontPrinter == null,
      clearKitchenPrinter: repository.kitchenPrinter == null,
    );
  }

  Future<void> scan() async {
    state = state.copyWith(isScanning: true, clearError: true);
    final repository = ref.read(printerRepositoryProvider);
    await repository.ensureDefaultBuiltInPrinter();
    final result = await ScanPrintersUsecase(repository).call(const NoParam());

    if (result.isFailure) {
      state = state.copyWith(
        isScanning: false,
        error: result.error,
      );
      _syncStations();
      return;
    }

    state = state.copyWith(
      isScanning: false,
      printers: result.data!,
    );
    _syncStations();
  }

  /// Assign [printer] to a station. Defaults to front for backward compatibility.
  Future<bool> select(
    PrinterProfileEntity printer, {
    required PrinterPaperWidth paperWidth,
    PrinterStationRole role = PrinterStationRole.front,
  }) async {
    state = state.copyWith(isConnecting: true, clearError: true);
    final profile = PrinterProfileEntity(
      id: printer.id,
      name: printer.name,
      connectionKind: printer.connectionKind,
      paperWidth: paperWidth,
      address: printer.address,
      port: printer.port,
      serviceUuid: printer.serviceUuid,
      characteristicUuid: printer.characteristicUuid,
    );
    final repository = ref.read(printerRepositoryProvider);
    final result = await repository.setStationPrinter(role, profile);

    if (result.isFailure) {
      state = state.copyWith(isConnecting: false, error: result.error);
      return false;
    }

    state = state.copyWith(isConnecting: false);
    _syncStations();
    return true;
  }

  Future<bool> setAsFront(
    PrinterProfileEntity printer, {
    required PrinterPaperWidth paperWidth,
  }) {
    return select(printer, paperWidth: paperWidth, role: PrinterStationRole.front);
  }

  Future<bool> setAsKitchen(
    PrinterProfileEntity printer, {
    required PrinterPaperWidth paperWidth,
  }) {
    return select(printer, paperWidth: paperWidth, role: PrinterStationRole.kitchen);
  }

  Future<bool> addNetworkPrinter({
    required String name,
    required String host,
    required int port,
    required PrinterPaperWidth paperWidth,
    PrinterStationRole role = PrinterStationRole.front,
  }) {
    final printer = PrinterProfileEntity(
      id: 'network:$host:$port',
      name: name.trim().isEmpty ? host : name.trim(),
      connectionKind: PrinterConnectionKind.network,
      paperWidth: paperWidth,
      address: host.trim(),
      port: port,
    );

    return select(printer, paperWidth: paperWidth, role: role);
  }

  Future<bool> testPrint([PrinterStationRole role = PrinterStationRole.front]) async {
    state = state.copyWith(isPrinting: true, clearError: true);
    final repository = ref.read(printerRepositoryProvider);
    final result = await repository.testPrintFor(role);

    if (result.isFailure) {
      state = state.copyWith(isPrinting: false, error: result.error);
      return false;
    }

    state = state.copyWith(isPrinting: false);
    return true;
  }

  /// Clear front and/or kitchen assignment for [printerId] (double-tap cancel).
  Future<bool> clearAssignmentForPrinter(String printerId) async {
    final repository = ref.read(printerRepositoryProvider);
    var ok = true;
    if (repository.frontPrinter?.id == printerId) {
      final result = await repository.clearStationPrinter(PrinterStationRole.front);
      if (result.isFailure) {
        state = state.copyWith(error: result.error);
        ok = false;
      }
    }
    if (repository.kitchenPrinter?.id == printerId) {
      final result = await repository.clearStationPrinter(PrinterStationRole.kitchen);
      if (result.isFailure) {
        state = state.copyWith(error: result.error);
        ok = false;
      }
    }
    _syncStations();
    return ok;
  }
}
