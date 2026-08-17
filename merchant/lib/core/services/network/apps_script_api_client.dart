import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/app_config.dart';

class AppsScriptApiClient {
  final http.Client _client;

  AppsScriptApiClient(this._client);

  /// Fire-and-forget local mismatch / update failures → Sheet `_PosAudit`.
  void reportClientError({
    required String code,
    String kind = 'clientError',
    String? phone,
    String? detail,
    Map<String, dynamic>? device,
    String? appVersion,
    String? versionCode,
  }) {
    if (!AppConfig.isApiConfigured) return;
    final trimmedCode = code.trim();
    if (trimmedCode.isEmpty) return;
    unawaited(() async {
      try {
        await post({
          'action': 'reportClientError',
          'code': trimmedCode,
          'kind': kind,
          'phone': phone ?? '',
          'detail': (detail ?? '').toString(),
          'device': device ?? const <String, dynamic>{},
          'appVersion': appVersion ?? '',
          'versionCode': versionCode ?? '',
        });
      } catch (_) {}
    }());
  }

  Future<Map<String, dynamic>> post(
    Map<String, dynamic> payload, {
    Duration timeout = const Duration(seconds: 45),
  }) async {
    if (!AppConfig.isApiConfigured) {
      throw StateError(
        'Google Apps Script URL is not configured. Build with --dart-define=APPS_SCRIPT_URL=... .',
      );
    }

    // Apps Script Web Apps respond with 302 → googleusercontent echo URL.
    // Auto-follow often re-POSTs and returns HTML; disable redirects and GET the Location.
    final request = http.Request('POST', Uri.parse(AppConfig.appsScriptUrl))
      ..followRedirects = false
      ..headers.addAll(const {'Content-Type': 'application/json'})
      ..body = jsonEncode(payload);

    final streamed = await _client.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed).timeout(timeout);
    final decoded = await _decodeResponse(response, timeout: timeout);
    if (decoded['ok'] != true) {
      throw StateError(decoded['error'] as String? ?? 'Server request failed.');
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Server returned no valid data.');
    }

    return data;
  }

  Future<Map<String, dynamic>> _decodeResponse(
    http.Response response, {
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final direct = _tryParseJsonObject(response.body);
    if (direct != null) {
      return direct;
    }

    final location = response.headers['location'] ?? response.headers['Location'];
    if (location != null && location.isNotEmpty) {
      final redirected = await _client.get(Uri.parse(location)).timeout(timeout);
      final parsed = _tryParseJsonObject(redirected.body);
      if (parsed != null) {
        return parsed;
      }
    }

    // Some runtimes still auto-resolve and leave HTML; last resort: surface HTTP code.
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Server request failed (HTTP ${response.statusCode}).');
    }

    throw const FormatException('Invalid server response format.');
  }

  Map<String, dynamic>? _tryParseJsonObject(String raw) {
    final body = raw.trim();
    if (body.isEmpty || !body.startsWith('{')) {
      return null;
    }
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return null;
  }
}
