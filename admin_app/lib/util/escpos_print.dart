import 'dart:convert';
import 'dart:io';

/// Send plain text to a network ESC/POS printer (typically :9100).
Future<void> printEscPos({
  required String hostPort,
  required String text,
}) async {
  final trimmed = hostPort.trim();
  if (trimmed.isEmpty) throw Exception('未设置打印机地址');
  final parts = trimmed.split(':');
  final host = parts.first.trim();
  final port = parts.length > 1 ? int.tryParse(parts[1].trim()) ?? 9100 : 9100;
  if (host.isEmpty) throw Exception('打印机地址无效');
  final socket = await Socket.connect(host, port, timeout: const Duration(seconds: 5));
  try {
    socket.add(const [0x1B, 0x40]); // init
    socket.add(utf8.encode(text.replaceAll('\n', '\r\n')));
    socket.add(const [0x0A, 0x0A, 0x1D, 0x56, 0x00]); // feed + cut
    await socket.flush();
  } finally {
    await socket.close();
  }
}
