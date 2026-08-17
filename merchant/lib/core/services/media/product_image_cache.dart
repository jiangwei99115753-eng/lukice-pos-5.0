import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Disk cache for product images (Drive URLs).
/// Does not change Menu truth — only stores bytes keyed by URL.
class ProductImageCache {
  ProductImageCache._();

  static const maxBytes = 200 * 1024;
  static Directory? _dir;
  static final Map<String, Future<File?>> _inflight = {};

  static Future<Directory> _cacheDir() async {
    if (_dir != null) {
      return _dir!;
    }
    final root = await getApplicationSupportDirectory();
    final dir = Directory(p.join(root.path, 'product_images'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _dir = dir;
    return dir;
  }

  static String _keyForUrl(String url) {
    return sha256.convert(utf8.encode(url)).toString();
  }

  static Future<File> _fileForUrl(String url) async {
    final dir = await _cacheDir();
    return File(p.join(dir.path, '${_keyForUrl(url)}.img'));
  }

  /// Returns a local file if cached or freshly downloaded; null on failure.
  static Future<File?> getFile(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      return Future<File?>.value(null);
    }
    return _inflight.putIfAbsent(trimmed, () async {
      try {
        return await _downloadOrOpen(trimmed);
      } finally {
        _inflight.remove(trimmed);
      }
    });
  }

  static Future<File?> _downloadOrOpen(String trimmed) async {
    try {
      final file = await _fileForUrl(trimmed);
      if (await file.exists() && await file.length() > 0) {
        return file;
      }

      final client = http.Client();
      try {
        final request = http.Request('GET', Uri.parse(trimmed));
        final streamed = await client.send(request).timeout(
              const Duration(seconds: 20),
            );
        if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
          return null;
        }
        final declared = streamed.contentLength;
        if (declared != null && declared > maxBytes) {
          return null;
        }

        final builder = BytesBuilder(copy: false);
        await for (final chunk in streamed.stream.timeout(
          const Duration(seconds: 20),
        )) {
          builder.add(chunk);
          if (builder.length > maxBytes) {
            return null;
          }
        }
        final bytes = builder.takeBytes();
        if (bytes.isEmpty) {
          return null;
        }
        await file.writeAsBytes(bytes, flush: true);
        return file;
      } finally {
        client.close();
      }
    } catch (_) {
      return null;
    }
  }

  /// Prefetch after menu sync — limited concurrency to protect P9 memory/CPU.
  static Future<void> prefetchUrls(Iterable<String?> urls) async {
    final list = <String>[];
    final seen = <String>{};
    for (final raw in urls) {
      final url = raw?.trim() ?? '';
      if (url.isEmpty || !seen.add(url)) {
        continue;
      }
      list.add(url);
    }
    if (list.isEmpty) {
      return;
    }
    const workers = 2;
    var next = 0;
    Future<void> worker() async {
      while (true) {
        final i = next++;
        if (i >= list.length) {
          return;
        }
        await getFile(list[i]);
      }
    }

    await Future.wait(List.generate(workers, (_) => worker()));
  }
}
