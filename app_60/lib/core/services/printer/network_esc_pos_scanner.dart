import 'dart:async';
import 'dart:io';

/// LAN ESC/POS discovery (TCP 9100) — same path on Windows, Linux, and macOS.
///
/// Uses [NetworkInterface] (Ethernet + Wi-Fi). Avoids Wi-Fi-only APIs that often
/// return empty on desktop Ethernet.
class NetworkEscPosScanner {
  NetworkEscPosScanner._();

  static const defaultPort = 9100;

  /// Returns hosts that accepted a TCP connection on [port].
  ///
  /// [priorityHosts] are probed first with a longer timeout (e.g. last-used IP).
  static Future<List<ScannedNetworkPrinter>> scan({
    int port = defaultPort,
    Duration hostTimeout = const Duration(milliseconds: 450),
    Duration priorityTimeout = const Duration(milliseconds: 1500),
    Duration overallTimeout = const Duration(seconds: 18),
    int concurrency = 48,
    Iterable<String> priorityHosts = const [],
  }) async {
    final subnets = await localIpv4Subnets();
    if (subnets.isEmpty && priorityHosts.isEmpty) {
      return const [];
    }

    final found = <ScannedNetworkPrinter>[];
    final seen = <String>{};

    Future<void> tryHost(String host, Duration timeout) async {
      final open = await _probe(host, port, timeout);
      if (!open) {
        return;
      }
      final key = '$host:$port';
      if (seen.add(key)) {
        found.add(ScannedNetworkPrinter(host: host, port: port));
      }
    }

    final priority = <String>{
      for (final host in priorityHosts)
        if (host.trim().isNotEmpty) host.trim(),
    };
    await Future.wait([
      for (final host in priority) tryHost(host, priorityTimeout),
    ]);

    final hosts = <String>[
      for (final subnet in subnets)
        for (var i = 1; i <= 254; i++) '$subnet.$i',
    ]..removeWhere(priority.contains);

    var index = 0;
    Future<void> worker() async {
      while (true) {
        if (index >= hosts.length) {
          return;
        }
        final host = hosts[index++];
        await tryHost(host, hostTimeout);
      }
    }

    final workers = List.generate(
      concurrency.clamp(1, 64),
      (_) => worker(),
    );

    await Future.any([
      Future.wait(workers),
      Future<void>.delayed(overallTimeout),
    ]);

    found.sort((a, b) => a.host.compareTo(b.host));
    return found;
  }

  /// IPv4 /24 prefixes for active non-loopback interfaces (e.g. `192.168.1`).
  static Future<List<String>> localIpv4Subnets() async {
    final prefixes = <String>{};

    try {
      final interfaces = await NetworkInterface.list(
        includeLinkLocal: false,
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          final prefix = _subnetPrefix(addr.address);
          if (prefix != null) {
            prefixes.add(prefix);
          }
        }
      }
    } catch (_) {
      // Ignore — fall through to empty / caller handles.
    }

    return prefixes.toList()..sort();
  }

  static String? _subnetPrefix(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) {
      return null;
    }
    if (parts[0] == '127' || parts[0] == '169') {
      return null;
    }
    return '${parts[0]}.${parts[1]}.${parts[2]}';
  }

  static Future<bool> _probe(String host, int port, Duration timeout) async {
    try {
      final socket = await Socket.connect(host, port, timeout: timeout);
      await socket.close();
      socket.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }
}

class ScannedNetworkPrinter {
  final String host;
  final int port;

  ScannedNetworkPrinter({
    required this.host,
    required this.port,
  });

  String get label => '$host:$port';
}
