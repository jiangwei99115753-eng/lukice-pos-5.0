/// Local admin printer (one profile). Same kinds as 4.0 merchant POS.
enum AdminPrinterKind { builtIn, network, usb, bluetooth, ble }

class AdminPrinterProfile {
  const AdminPrinterProfile({
    required this.id,
    required this.name,
    required this.kind,
    this.address,
    this.port,
    this.paperWidth = 'mm58',
    this.serviceUuid,
    this.characteristicUuid,
  });

  final String id;
  final String name;
  final AdminPrinterKind kind;
  final String? address;
  final int? port;
  final String paperWidth;
  final String? serviceUuid;
  final String? characteristicUuid;

  bool get isBuiltIn => kind == AdminPrinterKind.builtIn;

  /// Legacy `host:port` string used by older prefs / network-only UI.
  String get hostPort {
    if (kind != AdminPrinterKind.network) return '';
    final host = (address ?? '').trim();
    if (host.isEmpty) return '';
    return '$host:${port ?? 9100}';
  }

  String get paperLabel => switch (paperWidth) {
        'mm72' => '72mm',
        'mm80' => '80mm',
        _ => '58mm',
      };

  AdminPrinterProfile copyWith({
    String? id,
    String? name,
    AdminPrinterKind? kind,
    String? address,
    int? port,
    String? paperWidth,
    String? serviceUuid,
    String? characteristicUuid,
  }) {
    return AdminPrinterProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      address: address ?? this.address,
      port: port ?? this.port,
      paperWidth: paperWidth ?? this.paperWidth,
      serviceUuid: serviceUuid ?? this.serviceUuid,
      characteristicUuid: characteristicUuid ?? this.characteristicUuid,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind.name,
        'address': address,
        'port': port,
        'paperWidth': paperWidth,
        'serviceUuid': serviceUuid,
        'characteristicUuid': characteristicUuid,
      };

  factory AdminPrinterProfile.fromJson(Map<String, dynamic> json) {
    return AdminPrinterProfile(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      kind: _kindFrom('${json['kind'] ?? ''}'),
      address: _optString(json['address']),
      port: json['port'] is num ? (json['port'] as num).toInt() : int.tryParse('${json['port'] ?? ''}'),
      paperWidth: _paperFrom('${json['paperWidth'] ?? ''}'),
      serviceUuid: _optString(json['serviceUuid']),
      characteristicUuid: _optString(json['characteristicUuid']),
    );
  }

  /// Migrate old name + `host:port` prefs.
  factory AdminPrinterProfile.networkLegacy({required String name, required String hostPort}) {
    final trimmed = hostPort.trim();
    final parts = trimmed.split(':');
    final host = parts.first.trim();
    final port = parts.length > 1 ? int.tryParse(parts[1].trim()) ?? 9100 : 9100;
    return AdminPrinterProfile(
      id: 'network:$host:$port',
      name: name.trim().isEmpty ? 'Network $host' : name.trim(),
      kind: AdminPrinterKind.network,
      address: host,
      port: port,
      paperWidth: 'mm72',
    );
  }

  static AdminPrinterKind _kindFrom(String raw) {
    switch (raw.trim()) {
      case 'builtIn':
        return AdminPrinterKind.builtIn;
      case 'usb':
        return AdminPrinterKind.usb;
      case 'bluetooth':
        return AdminPrinterKind.bluetooth;
      case 'ble':
        return AdminPrinterKind.ble;
      default:
        return AdminPrinterKind.network;
    }
  }

  static String _paperFrom(String raw) {
    switch (raw.trim()) {
      case 'mm72':
      case '72':
        return 'mm72';
      case 'mm80':
      case '80':
        return 'mm80';
      default:
        return 'mm58';
    }
  }

  static String? _optString(dynamic v) {
    final s = '${v ?? ''}'.trim();
    return s.isEmpty ? null : s;
  }
}
