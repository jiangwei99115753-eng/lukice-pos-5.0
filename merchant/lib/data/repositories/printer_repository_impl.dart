import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_esc_pos_printer/unified_esc_pos_printer.dart';

import '../../core/common/result.dart';
import '../../core/l10n/app_locale.dart';
import '../../core/l10n/receipt_strings.dart';
import '../../core/platform/app_runtime.dart';
import '../../core/services/menu/menu_localized_text.dart';
import '../../core/services/printer/network_esc_pos_scanner.dart';
import '../../core/services/printer/receipt_builder_service.dart';
import '../../domain/entities/auth_session_entity.dart';
import '../../domain/entities/fx_exchange_entity.dart';
import '../../domain/entities/printer_profile_entity.dart';
import '../../domain/entities/receipt_shop_info.dart';
import '../../domain/entities/sale_entity.dart';
import '../../domain/entities/sale_item_entity.dart';
import '../../domain/repositories/printer_repository.dart';
import '../datasources/interfaces/auth_datasource.dart';
import '../models/printer_profile_model.dart';

class PrinterRepositoryImpl implements PrinterRepository {
  /// Persisted front (receipt) printer — legacy key kept for migration.
  static const _frontPrinterKey = 'selected_printer_profile';
  static const _kitchenPrinterKey = 'kitchen_printer_profile';
  static const _paperPrefsKey = 'printer_paper_width_prefs';
  static const _builtInChannel = MethodChannel('com.lukice.pos.v4/built_in_printer');

  /// 本机热敏（P9 ThermalPrinter）。无偏好时默认本机。
  static const builtInPrinter = PrinterProfileEntity(
    id: 'built-in',
    name: 'Built-in printer',
    connectionKind: PrinterConnectionKind.builtIn,
    paperWidth: PrinterPaperWidth.mm58,
  );

  final SharedPreferences _sharedPreferences;
  final PrinterManager _manager;
  final AuthLocalDatasource? _authLocalDatasource;

  PrinterProfileEntity? _frontPrinter;
  PrinterProfileEntity? _kitchenPrinter;
  final Map<String, PrinterPaperWidth> _paperPrefs = {};

  PrinterRepositoryImpl({
    required SharedPreferences sharedPreferences,
    AuthLocalDatasource? authLocalDatasource,
    PrinterManager? manager,
  })  : _sharedPreferences = sharedPreferences,
        _authLocalDatasource = authLocalDatasource,
        _manager = manager ?? PrinterManager() {
    _frontPrinter = _readStationPrinter(_frontPrinterKey);
    _kitchenPrinter = _readStationPrinter(_kitchenPrinterKey);
    // One printer one role: if same id was somehow stored on both, keep front.
    if (_frontPrinter != null &&
        _kitchenPrinter != null &&
        _frontPrinter!.id == _kitchenPrinter!.id) {
      _kitchenPrinter = null;
      Future(() => _sharedPreferences.remove(_kitchenPrinterKey));
    }
    _loadPaperPrefs();
    if (_frontPrinter == null && _isAndroid) {
      _frontPrinter = builtInPrinter;
      // Persist default so next launch is not empty
      Future(() => _persistStation(PrinterStationRole.front, builtInPrinter));
    }
  }

  bool get _isAndroid => AppRuntime.isAndroid;

  @override
  PrinterProfileEntity? get selectedPrinter => _frontPrinter;

  @override
  PrinterProfileEntity? get frontPrinter => _frontPrinter;

  @override
  PrinterProfileEntity? get kitchenPrinter => _kitchenPrinter;

  PrinterProfileEntity? _activePrinterFor(PrinterStationRole role) {
    return switch (role) {
      PrinterStationRole.front => _frontPrinter,
      PrinterStationRole.kitchen => _kitchenPrinter,
    };
  }

  String _keyFor(PrinterStationRole role) {
    return switch (role) {
      PrinterStationRole.front => _frontPrinterKey,
      PrinterStationRole.kitchen => _kitchenPrinterKey,
    };
  }

  @override
  Future<Result<bool>> isBuiltInPrinterAvailable() async {
    if (!_isAndroid) {
      return Result.success(false);
    }

    try {
      final isAvailable = await _builtInChannel.invokeMethod<bool>('isAvailable');

      return Result.success(isAvailable ?? false);
    } on PlatformException catch (error) {
      return Result.failure(error.message ?? 'Could not check built-in printer.');
    } on MissingPluginException {
      return Result.success(false);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  @override
  Future<Result<void>> ensureDefaultBuiltInPrinter() async {
    if (_frontPrinter != null || !_isAndroid) {
      return Result.success(null);
    }

    return setStationPrinter(PrinterStationRole.front, builtInPrinter);
  }

  @override
  Future<Result<List<PrinterProfileEntity>>> scanPrinters() async {
    final profiles = <PrinterProfileEntity>[];
    final seenIds = <String>{};

    void addProfile(PrinterProfileEntity profile) {
      if (seenIds.add(profile.id)) {
        profiles.add(profile);
      }
    }

    PrinterPaperWidth paperFor(String id, {PrinterPaperWidth fallback = PrinterPaperWidth.mm80}) {
      return _paperPrefs[id] ??
          (_frontPrinter?.id == id
              ? _frontPrinter!.paperWidth
              : _kitchenPrinter?.id == id
                  ? _kitchenPrinter!.paperWidth
                  : fallback);
    }

    // Android: always list built-in thermal.
    if (_isAndroid) {
      addProfile(
        PrinterProfileEntity(
          id: builtInPrinter.id,
          name: builtInPrinter.name,
          connectionKind: PrinterConnectionKind.builtIn,
          paperWidth: paperFor(builtInPrinter.id, fallback: PrinterPaperWidth.mm58),
        ),
      );
    }

    // Keep assigned printers visible even if this scan misses them.
    void addAssigned(PrinterProfileEntity? assigned) {
      if (assigned == null || assigned.isBuiltIn) {
        return;
      }
      addProfile(
        PrinterProfileEntity(
          id: assigned.id,
          name: assigned.name,
          connectionKind: assigned.connectionKind,
          paperWidth: paperFor(assigned.id, fallback: assigned.paperWidth),
          address: assigned.address,
          port: assigned.port,
          serviceUuid: assigned.serviceUuid,
          characteristicUuid: assigned.characteristicUuid,
        ),
      );
    }

    addAssigned(_frontPrinter);
    addAssigned(_kitchenPrinter);

    // One-shot parallel discovery: network + USB (+ Bluetooth when possible).
    final canScanBluetooth = await _requestBluetoothPermissions();

    final assignedNetworkHosts = <String>[
      for (final p in [_frontPrinter, _kitchenPrinter])
        if (p?.connectionKind == PrinterConnectionKind.network)
          ...(p?.address?.trim().isNotEmpty == true ? [p!.address!.trim()] : <String>[]),
    ];
    final priorityHosts = <String>[
      ...assignedNetworkHosts,
      // Last known network printer from prefs (even if not currently selected).
      ..._paperPrefs.keys
          .where((id) => id.startsWith('network:'))
          .map((id) {
            final parts = id.split(':');
            return parts.length >= 2 ? parts[1] : '';
          })
          .where((host) => host.isNotEmpty),
    ];
    final networkFuture = NetworkEscPosScanner.scan(
      priorityHosts: priorityHosts,
    );
    final wirelessFuture = () async {
      final types = <PrinterConnectionType>{
        PrinterConnectionType.usb,
        if (canScanBluetooth.isSuccess) ...{
          PrinterConnectionType.bluetooth,
          PrinterConnectionType.ble,
        },
      };
      try {
        return await _manager.scanPrinters(
          timeout: const Duration(seconds: 8),
          types: types,
        );
      } catch (_) {
        return <PrinterDevice>[];
      }
    }();

    final networkHits = await networkFuture;
    final wirelessDevices = await wirelessFuture;

    for (final hit in networkHits) {
      final id = 'network:${hit.host}:${hit.port}';
      addProfile(
        PrinterProfileEntity(
          id: id,
          name: 'Network printer · ${hit.host}',
          connectionKind: PrinterConnectionKind.network,
          // Many ESC/POS LAN thermals (incl. 72mm models) default better as 72.
          paperWidth: paperFor(id, fallback: PrinterPaperWidth.mm72),
          address: hit.host,
          port: hit.port,
        ),
      );
    }

    for (final device in wirelessDevices) {
      if (device is NetworkPrinterDevice) {
        continue;
      }
      final profile = _fromDevice(device);
      addProfile(
        PrinterProfileEntity(
          id: profile.id,
          name: profile.name,
          connectionKind: profile.connectionKind,
          paperWidth: paperFor(profile.id, fallback: profile.paperWidth),
          address: profile.address,
          port: profile.port,
          serviceUuid: profile.serviceUuid,
          characteristicUuid: profile.characteristicUuid,
        ),
      );
    }

    // Stable order: built-in → network → usb → bluetooth/ble
    int rank(PrinterConnectionKind kind) => switch (kind) {
          PrinterConnectionKind.builtIn => 0,
          PrinterConnectionKind.network => 1,
          PrinterConnectionKind.usb => 2,
          PrinterConnectionKind.bluetooth => 3,
          PrinterConnectionKind.ble => 4,
        };
    profiles.sort((a, b) {
      final byKind = rank(a.connectionKind).compareTo(rank(b.connectionKind));
      if (byKind != 0) {
        return byKind;
      }
      return a.name.compareTo(b.name);
    });

    return Result.success(profiles);
  }

  @override
  Future<Result<void>> setStationPrinter(
    PrinterStationRole role,
    PrinterProfileEntity printer,
  ) async {
    try {
      if (!printer.isBuiltIn) {
        await _manager.connect(_toDevice(printer), timeout: const Duration(seconds: 10));
      }

      // One printer one role: clear the other station if it holds the same id.
      final otherRole = role == PrinterStationRole.front
          ? PrinterStationRole.kitchen
          : PrinterStationRole.front;
      final other = _activePrinterFor(otherRole);
      if (other != null && other.id == printer.id) {
        await _clearStationMemory(otherRole);
      }

      final normalized = _normalizeBuiltInProfile(printer);
      await _persistStation(role, normalized);
      _setStationMemory(role, normalized);

      return Result.success(null);
    } on PrinterException catch (error) {
      return Result.failure(error.message);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  @override
  Future<Result<void>> selectPrinter(PrinterProfileEntity printer) {
    return setStationPrinter(PrinterStationRole.front, printer);
  }

  Future<void> _persistStation(PrinterStationRole role, PrinterProfileEntity printer) async {
    _paperPrefs[printer.id] = printer.paperWidth;
    await _sharedPreferences.setString(
      _paperPrefsKey,
      jsonEncode(_paperPrefs.map((key, value) => MapEntry(key, value.name))),
    );
    final model = PrinterProfileModel.fromEntity(printer);
    await _sharedPreferences.setString(_keyFor(role), jsonEncode(model.toJson()));
  }

  void _setStationMemory(PrinterStationRole role, PrinterProfileEntity? printer) {
    switch (role) {
      case PrinterStationRole.front:
        _frontPrinter = printer;
      case PrinterStationRole.kitchen:
        _kitchenPrinter = printer;
    }
  }

  Future<void> _clearStationMemory(PrinterStationRole role) async {
    _setStationMemory(role, null);
    await _sharedPreferences.remove(_keyFor(role));
  }

  void _loadPaperPrefs() {
    final raw = _sharedPreferences.getString(_paperPrefsKey);
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in map.entries) {
        _paperPrefs[entry.key] = PrinterPaperWidth.values.byName(entry.value as String);
      }
    } catch (_) {
      // Ignore corrupt prefs.
    }
  }

  @override
  Future<Result<void>> clearStationPrinter(PrinterStationRole role) async {
    try {
      final clearing = _activePrinterFor(role);
      await _clearStationMemory(role);

      final remaining = _activePrinterFor(
        role == PrinterStationRole.front
            ? PrinterStationRole.kitchen
            : PrinterStationRole.front,
      );
      final stillNeedsConnection = remaining != null &&
          !remaining.isBuiltIn &&
          clearing != null &&
          remaining.id == clearing.id;

      if (!stillNeedsConnection &&
          clearing != null &&
          !clearing.isBuiltIn &&
          _manager.isConnected &&
          _deviceId(_manager.connectedDevice) == clearing.id) {
        await _manager.disconnect();
      }

      return Result.success(null);
    } on PrinterException catch (error) {
      return Result.failure(error.message);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  @override
  Future<Result<void>> clearSelectedPrinter() {
    return clearStationPrinter(PrinterStationRole.front);
  }

  @override
  Future<Result<void>> printSale(SaleEntity sale) async {
    final printer = _frontPrinter;

    if (printer == null) {
      return Result.failure('No printer selected.');
    }

    try {
      final shop = await _loadShopInfo();
      final strings = _receiptStrings();
      final localized = _localizeSaleNames(sale);
      if (printer.isBuiltIn) {
        return _printBuiltInReceipt(
          ReceiptBuilderService.buildSaleReceiptPlainText(
            localized,
            shop: shop,
            strings: strings,
          ),
        );
      }

      final ticket = await ReceiptBuilderService.buildSaleReceipt(
        localized,
        paperWidth: printer.paperWidth,
        shop: shop,
        strings: strings,
      );

      return _printTicket(printer, ticket);
    } on PrinterException catch (error) {
      return Result.failure(error.message);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  @override
  Future<Result<void>> printFxExchange(FxExchangeEntity exchange) async {
    final printer = _frontPrinter;

    if (printer == null) {
      return Result.failure('No printer selected.');
    }

    try {
      final shop = await _loadShopInfo();
      final strings = _receiptStrings();
      final text = ReceiptBuilderService.buildFxExchangeReceiptPlainText(
        exchange,
        shop: shop,
        strings: strings,
      );
      if (printer.isBuiltIn) {
        return _printBuiltInReceipt(text);
      }

      final ticket = await ReceiptBuilderService.buildPlainTextTicket(
        text,
        paperWidth: printer.paperWidth,
      );
      return _printTicket(printer, ticket);
    } on PrinterException catch (error) {
      return Result.failure(error.message);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  @override
  Future<Result<void>> printPlainText(String text) async {
    final printer = _frontPrinter;

    if (printer == null) {
      return Result.failure('No printer selected.');
    }

    try {
      if (printer.isBuiltIn) {
        return _printBuiltInReceipt(text);
      }

      final ticket = await ReceiptBuilderService.buildPlainTextTicket(
        text,
        paperWidth: printer.paperWidth,
      );
      return _printTicket(printer, ticket);
    } on PrinterException catch (error) {
      return Result.failure(error.message);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  @override
  /// Print kitchen ticket. Requires a configured kitchen printer.
  Future<Result<void>> printKitchenTicket({
    required String tableName,
    required List<({String name, double quantity, String? note})> items,
    DateTime? printedAt,
  }) async {
    final printer = _kitchenPrinter;

    if (printer == null) {
      return Result.failure('No kitchen printer selected.');
    }

    try {
      final strings = _receiptStrings();
      final localizedItems = _localizeKitchenItems(items);
      if (printer.isBuiltIn) {
        // Kitchen tickets: plain text only (no brand logo).
        return _printBuiltInText(
          ReceiptBuilderService.buildKitchenTicketPlainText(
            tableName: tableName,
            items: localizedItems,
            printedAt: printedAt,
            strings: strings,
          ),
        );
      }

      final ticket = await ReceiptBuilderService.buildKitchenTicket(
        paperWidth: printer.paperWidth,
        tableName: tableName,
        items: localizedItems,
        printedAt: printedAt,
        strings: strings,
      );

      return _printTicket(printer, ticket);
    } on PrinterException catch (error) {
      return Result.failure(error.message);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  @override
  Future<Result<void>> testPrint() {
    return testPrintFor(PrinterStationRole.front);
  }

  @override
  Future<Result<void>> testPrintFor(PrinterStationRole role) async {
    final printer = _activePrinterFor(role);

    if (printer == null) {
      return Result.failure(
        role == PrinterStationRole.kitchen
            ? 'No kitchen printer selected.'
            : 'No printer selected.',
      );
    }

    try {
      final shop = await _loadShopInfo();
      final strings = _receiptStrings();
      if (printer.isBuiltIn) {
        if (role == PrinterStationRole.kitchen) {
          return _printBuiltInText(
            ReceiptBuilderService.buildKitchenTicketPlainText(
              tableName: 'TEST',
              items: const [
                (name: 'Kitchen test item', quantity: 1, note: 'Test print'),
              ],
              strings: strings,
            ),
          );
        }
        return _printBuiltInReceipt(
          ReceiptBuilderService.buildTestReceiptPlainText(shop: shop, strings: strings),
        );
      }

      if (role == PrinterStationRole.kitchen) {
        final ticket = await ReceiptBuilderService.buildKitchenTicket(
          paperWidth: printer.paperWidth,
          tableName: 'TEST',
          items: const [
            (name: 'Kitchen test item', quantity: 1, note: 'Test print'),
          ],
          strings: strings,
        );
        return _printTicket(printer, ticket);
      }

      final ticket = await ReceiptBuilderService.buildTestReceipt(
        printer.paperWidth,
        shop: shop,
        strings: strings,
      );

      return _printTicket(printer, ticket);
    } on PrinterException catch (error) {
      return Result.failure(error.message);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  ReceiptStrings _receiptStrings() {
    final ui = AppLocale.fromCode(_sharedPreferences.getString(LocalePrefs.ui));
    final raw = _sharedPreferences.getString(LocalePrefs.receipt);
    if (raw == null || raw.isEmpty || raw == LocalePrefs.receiptFollow) {
      return ReceiptStrings.of(ui);
    }
    return ReceiptStrings.of(AppLocale.fromCode(raw));
  }

  String _localizedMachineLabel(AuthSessionEntity session, ReceiptStrings strings) {
    final n = session.machineNo;
    if (n != null && n > 0) {
      return strings.machineN(n);
    }
    final raw = session.machineLabel.trim();
    final match = RegExp(r'(\d+)').firstMatch(raw);
    if (match != null) {
      return strings.machineN(int.parse(match.group(1)!));
    }
    return raw;
  }

  AppLocale _menuLocale() {
    final ui = AppLocale.fromCode(_sharedPreferences.getString(LocalePrefs.ui));
    final raw = _sharedPreferences.getString(LocalePrefs.menu);
    if (raw == null || raw.isEmpty || raw == LocalePrefs.menuFollow) {
      return ui;
    }
    return AppLocale.fromCode(raw);
  }

  SaleEntity _localizeSaleNames(SaleEntity sale) {
    final locale = _menuLocale();
    return SaleEntity(
      id: sale.id,
      eventType: sale.eventType,
      originalSaleId: sale.originalSaleId,
      orderNo: sale.orderNo,
      deviceId: sale.deviceId,
      userId: sale.userId,
      vipUserId: sale.vipUserId,
      vipNumber: sale.vipNumber,
      items: [
        for (final item in sale.items)
          SaleItemEntity(
            id: item.id,
            productId: item.productId,
            service: MenuLocalizedText.resolve(item.service, locale),
            quantity: item.quantity,
            price: item.price,
            total: item.total,
            note: item.note,
            requiresSettlement: item.requiresSettlement,
            supplierName: item.supplierName,
            supplierCost: item.supplierCost,
          ),
      ],
      subtotal: sale.subtotal,
      discountType: sale.discountType,
      discountValue: sale.discountValue,
      discountAmount: sale.discountAmount,
      total: sale.total,
      paymentMethod: sale.paymentMethod,
      receivedAmount: sale.receivedAmount,
      changeAmount: sale.changeAmount,
      note: sale.note,
      reason: sale.reason,
      createdAt: sale.createdAt,
      syncStatus: sale.syncStatus,
      uploadedAt: sale.uploadedAt,
    );
  }

  List<({String name, double quantity, String? note})> _localizeKitchenItems(
    List<({String name, double quantity, String? note})> items,
  ) {
    final locale = _menuLocale();
    return [
      for (final item in items)
        (
          name: MenuLocalizedText.resolve(item.name, locale),
          quantity: item.quantity,
          note: item.note,
        ),
    ];
  }

  Future<ReceiptShopInfo> _loadShopInfo() async {
    final session = await _authLocalDatasource?.getSession();
    if (session == null) {
      return const ReceiptShopInfo();
    }

    // Prefer company name for receipt header; fall back to login user / AdminConfig.
    final name = session.companyDisplayName.trim().isNotEmpty
        ? session.companyDisplayName.trim()
        : (session.user.displayName.trim().isNotEmpty
            ? session.user.displayName.trim()
            : session.merchantName.trim());
    final phone = session.companyPhone.trim().isNotEmpty
        ? session.companyPhone.trim()
        : (session.user.phone.trim().isNotEmpty
            ? session.user.phone.trim()
            : session.merchantPhone.trim());
    final staffName = session.user.displayName.trim().isNotEmpty
        ? session.user.displayName.trim()
        : session.user.phone.trim();
    final strings = _receiptStrings();
    final machine = _localizedMachineLabel(session, strings);
    final staffLabel = staffName.isEmpty
        ? machine
        : (machine.isEmpty ? staffName : '$staffName · $machine');

    return ReceiptShopInfo(
      merchantName: name,
      merchantPhone: phone,
      staffLabel: staffLabel,
    );
  }

  Future<Result<void>> _printBuiltInReceipt(String text) async {
    try {
      Uint8List? logoBytes;
      try {
        final data = await rootBundle.load(ReceiptShopInfo.logoAsset);
        final decoded = img.decodeImage(data.buffer.asUint8List());
        if (decoded != null) {
          // Compact mark on 58mm (~96px); match 52200007.
          final resized = img.copyResize(decoded, width: 120);
          logoBytes = Uint8List.fromList(img.encodePng(resized));
        }
      } catch (_) {
        logoBytes = null;
      }

      await _builtInChannel.invokeMethod<void>('printReceipt', {
        'text': text,
        if (logoBytes != null) 'logoPng': logoBytes,
      });
      return Result.success(null);
    } on PlatformException catch (error) {
      // Older native builds may only expose printText
      if (error.code == 'MethodNotImplemented' || error.message?.contains('not implemented') == true) {
        return _printBuiltInText(text);
      }
      return Result.failure(error.message ?? 'Built-in print failed.');
    } on MissingPluginException {
      return _printBuiltInText(text);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  Future<Result<void>> _printBuiltInText(String text) async {
    try {
      final printed = await _builtInChannel.invokeMethod<bool>('printText', text);

      if (printed != true) {
        return Result.failure('Built-in printer did not accept the job.');
      }

      return Result.success(null);
    } on PlatformException catch (error) {
      return Result.failure(error.message ?? 'Built-in print failed.');
    } on MissingPluginException {
      return Result.failure('This device does not support built-in printing.');
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  Future<Result<void>> _printTicket(PrinterProfileEntity printer, Ticket ticket) async {
    if (printer.isBuiltIn) {
      // Fallback: do not send raw ESC/POS bytes; convert to readable text
      return _printBuiltInText(
        String.fromCharCodes(ticket.bytes.where((b) => b == 10 || b >= 32)),
      );
    }

    final device = _toDevice(printer);

    try {
      await () async {
        // Always reconnect for network printers so a stale half-open socket
        // cannot hang writeBytes when Wi‑Fi drops.
        if (printer.connectionKind == PrinterConnectionKind.network ||
            !_manager.isConnected ||
            _deviceId(_manager.connectedDevice) != printer.id) {
          if (_manager.isConnected) {
            try {
              await _manager.disconnect();
            } catch (_) {}
          }
          await _manager.connect(device, timeout: const Duration(seconds: 8));
        }

        await _manager.printTicket(ticket);
      }().timeout(const Duration(seconds: 12));
    } on TimeoutException {
      try {
        await _manager.disconnect();
      } catch (_) {}
      return Result.failure(
        printer.connectionKind == PrinterConnectionKind.network
            ? 'Network print timed out (${printer.address}:${printer.port ?? 9100})'
            : 'Print timed out.',
      );
    } on PrinterException catch (error) {
      try {
        await _manager.disconnect();
      } catch (_) {}
      return Result.failure(
        printer.connectionKind == PrinterConnectionKind.network
            ? 'Network print failed (${printer.address}:${printer.port ?? 9100}): ${error.message}'
            : error.message,
      );
    } catch (error) {
      try {
        await _manager.disconnect();
      } catch (_) {}
      return Result.failure(
        printer.connectionKind == PrinterConnectionKind.network
            ? 'Network print failed (${printer.address}:${printer.port ?? 9100}): $error'
            : error.toString(),
      );
    }

    return Result.success(null);
  }

  Future<Result<void>> _requestBluetoothPermissions() async {
    // Desktop: no runtime BT permission gate — USB/BT scan is best-effort.
    if (!AppRuntime.isAndroid) {
      return Result.success(null);
    }

    final statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
    ].request();
    final denied = statuses.values.any((status) => status.isDenied || status.isPermanentlyDenied);

    if (denied) {
      return Result.failure('Bluetooth permission is required to search for printers.');
    }

    return Result.success(null);
  }

  PrinterProfileEntity _fromDevice(PrinterDevice device) {
    final id = _deviceId(device);
    final currentPaperWidth = _frontPrinter?.id == id
        ? _frontPrinter!.paperWidth
        : _kitchenPrinter?.id == id
            ? _kitchenPrinter!.paperWidth
            : PrinterPaperWidth.mm58;

    return switch (device) {
      NetworkPrinterDevice network => PrinterProfileEntity(
          id: _deviceId(network),
          name: network.name,
          connectionKind: PrinterConnectionKind.network,
          paperWidth: currentPaperWidth,
          address: network.host,
          port: network.port,
        ),
      BluetoothPrinterDevice bluetooth => PrinterProfileEntity(
          id: _deviceId(bluetooth),
          name: bluetooth.name,
          connectionKind: PrinterConnectionKind.bluetooth,
          paperWidth: currentPaperWidth,
          address: bluetooth.address,
        ),
      BlePrinterDevice ble => PrinterProfileEntity(
          id: _deviceId(ble),
          name: ble.name,
          connectionKind: PrinterConnectionKind.ble,
          paperWidth: currentPaperWidth,
          address: ble.deviceId,
          serviceUuid: ble.serviceUuid,
          characteristicUuid: ble.txCharacteristicUuid,
        ),
      UsbPrinterDevice usb => PrinterProfileEntity(
          id: _deviceId(usb),
          name: usb.name,
          connectionKind: PrinterConnectionKind.usb,
          paperWidth: currentPaperWidth,
          address: usb.identifier,
        ),
      _ => throw UnsupportedError('Unsupported printer type.'),
    };
  }

  PrinterDevice _toDevice(PrinterProfileEntity printer) {
    final address = printer.address;

    if (address == null || address.isEmpty) {
      throw ArgumentError('Printer address cannot be empty.');
    }

    return switch (printer.connectionKind) {
      PrinterConnectionKind.network => NetworkPrinterDevice(
          name: printer.name,
          host: address,
          port: printer.port ?? 9100,
        ),
      PrinterConnectionKind.bluetooth => BluetoothPrinterDevice(
          name: printer.name,
          address: address,
        ),
      PrinterConnectionKind.ble => BlePrinterDevice(
          name: printer.name,
          deviceId: address,
          serviceUuid: printer.serviceUuid,
          txCharacteristicUuid: printer.characteristicUuid,
        ),
      PrinterConnectionKind.usb => UsbPrinterDevice(
          name: printer.name,
          identifier: address,
          usbPlatform: defaultTargetPlatform == TargetPlatform.android ? UsbPlatform.android : UsbPlatform.desktop,
        ),
      PrinterConnectionKind.builtIn => throw ArgumentError('Built-in printer does not use the ESC/POS connector.'),
    };
  }

  String _deviceId(PrinterDevice? device) {
    return switch (device) {
      NetworkPrinterDevice network => 'network:${network.host}:${network.port}',
      BluetoothPrinterDevice bluetooth => 'bluetooth:${bluetooth.address}',
      BlePrinterDevice ble => 'ble:${ble.deviceId}',
      UsbPrinterDevice usb => 'usb:${usb.identifier}',
      _ => '',
    };
  }

  PrinterProfileEntity? _readStationPrinter(String key) {
    final json = _sharedPreferences.getString(key);

    if (json == null || json.isEmpty) {
      return null;
    }

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;

      return _normalizeBuiltInProfile(PrinterProfileModel.fromJson(map).toEntity());
    } catch (_) {
      return null;
    }
  }

  PrinterProfileEntity _normalizeBuiltInProfile(PrinterProfileEntity printer) {
    if (printer.id != builtInPrinter.id) {
      return printer;
    }
    return PrinterProfileEntity(
      id: builtInPrinter.id,
      name: builtInPrinter.name,
      connectionKind: PrinterConnectionKind.builtIn,
      paperWidth: printer.paperWidth,
      address: printer.address,
      port: printer.port,
      serviceUuid: printer.serviceUuid,
      characteristicUuid: printer.characteristicUuid,
    );
  }

  @override
  Future<void> dispose() async {
    await _manager.dispose();
  }
}
