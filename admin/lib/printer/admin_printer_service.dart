import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:unified_esc_pos_printer/unified_esc_pos_printer.dart';

import '../util/escpos_print.dart';
import 'admin_printer_profile.dart';
import 'network_esc_pos_scanner.dart';

/// 4.0-style discovery + print for the admin console (one local printer).
class AdminPrinterService {
  AdminPrinterService();

  static const builtInChannelName = 'com.lukice.lukice_pos_admin/built_in_printer';
  static const builtInId = 'built-in';
  static const MethodChannel _builtIn = MethodChannel(builtInChannelName);

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> builtInAvailable() async {
    if (!_isAndroid) return false;
    try {
      return await _builtIn.invokeMethod<bool>('isAvailable') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<List<AdminPrinterProfile>> scan({String? priorityHost}) async {
    final out = <AdminPrinterProfile>[];
    final seen = <String>{};

    void add(AdminPrinterProfile p) {
      if (p.id.isEmpty || !seen.add(p.id)) return;
      out.add(p);
    }

    if (_isAndroid) {
      final ok = await builtInAvailable();
      add(
        AdminPrinterProfile(
          id: builtInId,
          name: ok ? 'P9 内置打印机' : 'P9 内置打印机（本机可能不可用）',
          kind: AdminPrinterKind.builtIn,
          paperWidth: 'mm58',
        ),
      );
    }

    await _requestBluetoothPermissions();

    final networkFuture = NetworkEscPosScanner.scan(
      priorityHosts: [
        if ((priorityHost ?? '').trim().isNotEmpty) priorityHost!.trim(),
      ],
    );
    final wirelessFuture = () async {
      final manager = PrinterManager();
      try {
        return await manager.scanPrinters(
          timeout: const Duration(seconds: 8),
          types: {
            PrinterConnectionType.usb,
            PrinterConnectionType.bluetooth,
            PrinterConnectionType.ble,
          },
        );
      } catch (_) {
        return <PrinterDevice>[];
      } finally {
        await manager.dispose();
      }
    }();

    final networkHits = await networkFuture;
    final wireless = await wirelessFuture;

    for (final hit in networkHits) {
      add(
        AdminPrinterProfile(
          id: 'network:${hit.host}:${hit.port}',
          name: 'Network printer · ${hit.host}',
          kind: AdminPrinterKind.network,
          address: hit.host,
          port: hit.port,
          paperWidth: 'mm72',
        ),
      );
    }

    for (final device in wireless) {
      if (device is NetworkPrinterDevice) continue;
      add(_fromDevice(device));
    }

    int rank(AdminPrinterKind kind) => switch (kind) {
          AdminPrinterKind.builtIn => 0,
          AdminPrinterKind.network => 1,
          AdminPrinterKind.usb => 2,
          AdminPrinterKind.bluetooth => 3,
          AdminPrinterKind.ble => 4,
        };
    out.sort((a, b) {
      final byKind = rank(a.kind).compareTo(rank(b.kind));
      if (byKind != 0) return byKind;
      return a.name.compareTo(b.name);
    });
    return out;
  }

  Future<void> connect(AdminPrinterProfile profile) async {
    if (profile.isBuiltIn) {
      if (!await builtInAvailable()) {
        throw Exception('P9 内置打印机不可用');
      }
      return;
    }
    final address = (profile.address ?? '').trim();
    if (address.isEmpty) {
      throw Exception('打印机地址为空');
    }
    final manager = PrinterManager();
    try {
      await manager.connect(_toDevice(profile), timeout: const Duration(seconds: 10));
      await manager.disconnect();
    } finally {
      await manager.dispose();
    }
  }

  Future<void> printText(AdminPrinterProfile profile, String text) async {
    if (profile.isBuiltIn) {
      await _builtIn.invokeMethod<void>('printText', text);
      return;
    }
    if (profile.kind == AdminPrinterKind.network) {
      await printEscPos(hostPort: profile.hostPort, text: text);
      return;
    }
    final manager = PrinterManager();
    try {
      await manager.connect(_toDevice(profile), timeout: const Duration(seconds: 10));
      await manager.printBytes(_escPosBytes(text));
    } finally {
      try {
        await manager.disconnect();
      } catch (_) {}
      await manager.dispose();
    }
  }

  Future<void> _requestBluetoothPermissions() async {
    if (!_isAndroid) return;
    try {
      await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ].request();
    } catch (_) {
      // Desktop / denied: scan still runs best-effort.
    }
  }

  AdminPrinterProfile _fromDevice(PrinterDevice device) {
    return switch (device) {
      NetworkPrinterDevice network => AdminPrinterProfile(
          id: 'network:${network.host}:${network.port}',
          name: network.name.trim().isEmpty ? 'Network ${network.host}' : network.name,
          kind: AdminPrinterKind.network,
          address: network.host,
          port: network.port,
          paperWidth: 'mm72',
        ),
      BluetoothPrinterDevice bluetooth => AdminPrinterProfile(
          id: 'bluetooth:${bluetooth.address}',
          name: bluetooth.name.trim().isEmpty ? bluetooth.address : bluetooth.name,
          kind: AdminPrinterKind.bluetooth,
          address: bluetooth.address,
          paperWidth: 'mm58',
        ),
      BlePrinterDevice ble => AdminPrinterProfile(
          id: 'ble:${ble.deviceId}',
          name: ble.name.trim().isEmpty ? ble.deviceId : ble.name,
          kind: AdminPrinterKind.ble,
          address: ble.deviceId,
          paperWidth: 'mm58',
          serviceUuid: ble.serviceUuid,
          characteristicUuid: ble.txCharacteristicUuid,
        ),
      UsbPrinterDevice usb => AdminPrinterProfile(
          id: 'usb:${usb.identifier}',
          name: usb.name.trim().isEmpty ? usb.identifier : usb.name,
          kind: AdminPrinterKind.usb,
          address: usb.identifier,
          paperWidth: 'mm80',
        ),
      _ => throw UnsupportedError('Unsupported printer type: $device'),
    };
  }

  PrinterDevice _toDevice(AdminPrinterProfile printer) {
    final address = (printer.address ?? '').trim();
    if (address.isEmpty) {
      throw ArgumentError('Printer address cannot be empty.');
    }
    return switch (printer.kind) {
      AdminPrinterKind.network => NetworkPrinterDevice(
          name: printer.name,
          host: address,
          port: printer.port ?? 9100,
        ),
      AdminPrinterKind.bluetooth => BluetoothPrinterDevice(
          name: printer.name,
          address: address,
        ),
      AdminPrinterKind.ble => BlePrinterDevice(
          name: printer.name,
          deviceId: address,
          serviceUuid: printer.serviceUuid,
          txCharacteristicUuid: printer.characteristicUuid,
        ),
      AdminPrinterKind.usb => UsbPrinterDevice(
          name: printer.name,
          identifier: address,
          usbPlatform: _isAndroid ? UsbPlatform.android : UsbPlatform.desktop,
        ),
      AdminPrinterKind.builtIn => throw ArgumentError('Built-in printer does not use the ESC/POS connector.'),
    };
  }

  List<int> _escPosBytes(String text) {
    return <int>[
      0x1B,
      0x40,
      ...utf8.encode(text.replaceAll('\n', '\r\n')),
      0x0A,
      0x0A,
      0x1D,
      0x56,
      0x00,
    ];
  }
}
