import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../config/app_config.dart';
import '../../common/result.dart';
import '../../errors/app_error_codes.dart';
import '../../../domain/entities/app_update_entity.dart';
import '../network/apps_script_api_client.dart';

typedef DownloadProgress = void Function(int received, int? total);

/// In-app update: check Apps Script → download Drive artifact → install.
/// Android: P9=v7a / phone=arm64, two channels. Linux: zip replace + restart.
class AppUpdateService {
  static const _installChannel = MethodChannel('com.lukice.pos.v4/app_update');
  static const _linuxBinaryName = String.fromEnvironment(
    'LINUX_BINARY_NAME',
    defaultValue: 'lukice_pos_5',
  );

  final AppsScriptApiClient _apiClient;
  final http.Client _httpClient;

  AppUpdateService({
    required AppsScriptApiClient apiClient,
    required http.Client httpClient,
  })  : _apiClient = apiClient,
        _httpClient = httpClient;

  /// SUNMI V1 (`com.lukice.pos.v4.api22`) → `api22` before ABI heuristics.
  /// P9/v7a → `p9`. Phone/arm64 → `android`. Linux/Win separate.
  static Future<String> updatePlatformName() async {
    if (Platform.isLinux) return 'linux';
    if (Platform.isWindows) return 'win';
    if (Platform.isAndroid) {
      try {
        final packageName = (await PackageInfo.fromPlatform()).packageName;
        if (packageName == 'com.lukice.pos.v4.api22') {
          return 'api22';
        }
      } catch (_) {}
      try {
        final abis = (await DeviceInfoPlugin().androidInfo).supportedAbis
            .map((e) => e.toLowerCase())
            .toList(growable: false);
        if (abis.any((a) => a.contains('arm64'))) return 'android';
        if (abis.any((a) => a.contains('armeabi'))) return 'p9';
      } catch (_) {}
      return 'android';
    }
    return Platform.operatingSystem;
  }

  static bool get supportsAutomaticInstall =>
      Platform.isAndroid || Platform.isLinux;

  /// Silently remove cached packages for the installed version (and older).
  static Future<void> cleanupInstalledUpdateApks() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentCode = int.tryParse(info.buildNumber) ?? 0;
      final outDir = await _updatesDirectory();
      if (!outDir.existsSync()) {
        return;
      }

      await for (final entity in outDir.list()) {
        if (entity is! File) {
          continue;
        }
        final name = p.basename(entity.path);
        final match = RegExp(
          r'^lukice_pos-(?:p9|android|api22|linux)-[45]\.0-(\d+)\.(?:apk|zip)$',
        ).firstMatch(name);
        if (match == null) {
          await entity.delete();
          continue;
        }
        final code = int.tryParse(match.group(1)!) ?? 0;
        if (code <= currentCode) {
          await entity.delete();
        }
      }
    } catch (_) {
      // Silent by design.
    }
  }

  static Future<Directory> _updatesDirectory() async {
    final dir = await getTemporaryDirectory();
    return Directory(p.join(dir.path, 'lukice_updates'));
  }

  static Directory linuxReleaseBundleDir() {
    final home = Platform.environment['HOME'] ?? '';
    return Directory(p.join(home, _linuxBinaryName, 'build', 'linux', 'x64', 'release', 'bundle'));
  }

  /// Build candidate download URLs. Always prefer drive.usercontent.
  static List<String> _downloadCandidates(AppUpdateEntity update) {
    final id = update.driveFileId.trim();
    final urls = <String>[];

    void add(String? raw) {
      final value = (raw ?? '').trim();
      if (value.isEmpty || urls.contains(value)) {
        return;
      }
      urls.add(value);
    }

    if (id.isNotEmpty) {
      add(
        'https://drive.usercontent.google.com/download?id=${Uri.encodeComponent(id)}&export=download&confirm=t',
      );
      add(
        'https://drive.google.com/uc?export=download&confirm=t&id=${Uri.encodeComponent(id)}',
      );
    }

    final provided = update.downloadUrl.trim();
    if (provided.isNotEmpty) {
      final rewritten = _rewriteDriveUrl(provided, id);
      add(rewritten);
      add(provided);
    }

    return urls;
  }

  static String _rewriteDriveUrl(String url, String fileId) {
    if (fileId.isEmpty) {
      return url;
    }
    if (url.contains('drive.google.com/uc') || url.contains('drive.google.com/file')) {
      return 'https://drive.usercontent.google.com/download?id=${Uri.encodeComponent(fileId)}&export=download&confirm=t';
    }
    return url;
  }

  static bool _looksLikeZip(Uint8List head) {
    return head.length >= 4 && head[0] == 0x50 && head[1] == 0x4b;
  }

  Future<Result<AppUpdateEntity>> checkForUpdate() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentCode = int.tryParse(info.buildNumber) ?? 0;
      final data = await _apiClient.post({
        'action': 'getAppUpdate',
        'platform': await updatePlatformName(),
        'currentVersionCode': currentCode,
      });
      return Result.success(AppUpdateEntity.fromJson(data));
    } catch (error) {
      final raw = error.toString();
      if (raw.contains('TimeoutException') ||
          raw.contains('SocketException') ||
          raw.contains('HandshakeException') ||
          raw.contains('ClientException')) {
        return Result.failureCode(AppErrors.networkOrServer);
      }
      final code = AppErrors.normalize(error);
      if (code == AppErrors.unknown.code ||
          code == AppErrors.networkOrServer.code ||
          code == AppErrors.apiNotConfigured.code) {
        return Result.failureCode(
          code == AppErrors.apiNotConfigured.code
              ? AppErrors.apiNotConfigured
              : code == AppErrors.networkOrServer.code
                  ? AppErrors.networkOrServer
                  : AppErrors.updateCheckFailed,
        );
      }
      return Result.failure(error.toString());
    }
  }

  /// Download APK or zip (name depends on [AppUpdateEntity.channel]).
  Future<Result<File>> downloadApk(
    AppUpdateEntity update, {
    DownloadProgress? onProgress,
  }) =>
      downloadPackage(update, onProgress: onProgress);

  Future<Result<File>> downloadPackage(
    AppUpdateEntity update, {
    DownloadProgress? onProgress,
  }) async {
    final candidates = _downloadCandidates(update);
    if (candidates.isEmpty) {
      return Result.failureCode(AppErrors.updateMissingDownloadUrl);
    }

    Object? lastError;
    for (final url in candidates) {
      final result = await _downloadFromUrl(update, url, onProgress);
      if (result.isSuccess) {
        return result;
      }
      lastError = result.error;
      final code = AppErrors.normalize(result.error);
      if (code != AppErrors.updateDownloadHtml.code &&
          code != AppErrors.updateApkTooSmall.code &&
          code != AppErrors.updateDownloadHttpFailed.code) {
        return result;
      }
    }

    return Result.failure(lastError?.toString() ?? AppErrors.warningOf(AppErrors.updateDownloadHtml));
  }

  String _localFileName(AppUpdateEntity update) {
    if (update.isZip) {
      final channel = update.channel.isNotEmpty ? update.channel : 'linux';
      return 'lukice_pos-$channel-5.0-${update.versionCode}.zip';
    }
    final channel = update.channel.isNotEmpty ? update.channel : 'android';
    return 'lukice_pos-$channel-5.0-${update.versionCode}.apk';
  }

  Future<Result<File>> _downloadFromUrl(
    AppUpdateEntity update,
    String url,
    DownloadProgress? onProgress,
  ) async {
    try {
      final request = http.Request('GET', Uri.parse(url));
      request.headers['Accept'] = '*/*';
      request.headers['User-Agent'] = 'LukicePOS-Updater';
      final response = await _httpClient.send(request).timeout(const Duration(minutes: 15));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return Result.failureCode(AppErrors.updateDownloadHttpFailed);
      }

      final outDir = await _updatesDirectory();
      if (!outDir.existsSync()) {
        await outDir.create(recursive: true);
      }
      await cleanupInstalledUpdateApks();
      final file = File(p.join(outDir.path, _localFileName(update)));
      if (file.existsSync()) {
        await file.delete();
      }

      final total = response.contentLength;
      var received = 0;
      final head = BytesBuilder(copy: false);
      final sink = file.openWrite();
      try {
        await for (final chunk in response.stream) {
          if (head.length < 4) {
            final need = 4 - head.length;
            head.add(chunk.length <= need ? chunk : chunk.sublist(0, need));
          }
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(
            received,
            (total != null && total > 0)
                ? total
                : (update.fileSize > 0 ? update.fileSize : null),
          );
        }
      } finally {
        await sink.close();
      }

      if (received < 1024) {
        await file.delete();
        return Result.failureCode(AppErrors.updateApkTooSmall);
      }

      final headBytes = Uint8List.fromList(head.takeBytes());
      final contentType = response.headers['content-type'] ?? '';
      final isHtml = contentType.contains('text/html');
      if (isHtml || !_looksLikeZip(headBytes)) {
        await file.delete();
        return Result.failureCode(AppErrors.updateDownloadHtml);
      }

      if (update.sha256.isNotEmpty) {
        final digest = await sha256.bind(file.openRead()).first;
        final hex = digest.toString();
        if (hex != update.sha256) {
          await file.delete();
          _reportUpdateError(
            AppErrors.updateShaMismatch.code,
            'sha mismatch expected=${update.sha256} got=$hex vc=${update.versionCode}',
            versionCode: '${update.versionCode}',
          );
          return Result.failureCode(AppErrors.updateShaMismatch);
        }
      }

      return Result.success(file);
    } on TimeoutException {
      return Result.failureCode(AppErrors.updateDownloadTimeout);
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  /// Install downloaded package for the current platform.
  Future<Result<void>> installUpdate(AppUpdateEntity update, File file) async {
    if (Platform.isAndroid) {
      return installApk(file);
    }
    if (Platform.isLinux) {
      return installLinuxZip(file);
    }
    return Result.failureCode(AppErrors.updateAndroidOnly);
  }

  Future<Result<void>> installApk(File apkFile) async {
    if (!Platform.isAndroid) {
      return Result.failureCode(AppErrors.updateAndroidOnly);
    }

    try {
      final canInstall = await _installChannel.invokeMethod<bool>('canRequestPackageInstalls');
      if (canInstall == false) {
        await _installChannel.invokeMethod<void>('openInstallPermissionSettings');
        return Result.failureCode(AppErrors.updateInstallPermission);
      }

      await _installChannel.invokeMethod<void>('installApk', {
        'path': apkFile.absolute.path,
      });
      return Result.success(null);
    } on PlatformException catch (error) {
      _reportUpdateError(
        AppErrors.updateInstallFailed.code,
        '${error.code} ${error.message}',
      );
      return Result.failureCode(AppErrors.updateInstallFailed);
    } on MissingPluginException {
      return Result.failureCode(AppErrors.updatePluginMissing);
    } catch (error) {
      _reportUpdateError(AppErrors.updateInstallFailed.code, error.toString());
      return Result.failure(error.toString());
    }
  }

  void _reportUpdateError(String code, String detail, {String? versionCode}) {
    unawaited(() async {
      try {
        final info = await PackageInfo.fromPlatform();
        _apiClient.reportClientError(
          code: code,
          kind: 'updateFail',
          detail: detail,
          device: {
            'platform': Platform.operatingSystem,
            'appVersion': '${info.version}+${info.buildNumber}',
          },
          appVersion: '${info.version}+${info.buildNumber}',
          versionCode: versionCode ?? info.buildNumber,
        );
      } catch (_) {
        _apiClient.reportClientError(
          code: code,
          kind: 'updateFail',
          detail: detail,
          versionCode: versionCode,
        );
      }
    }());
  }

  /// Unzip Linux release bundle, replace `~/LINUX_BINARY_NAME/.../release/bundle`, restart.
  Future<Result<void>> installLinuxZip(File zipFile) async {
    if (!Platform.isLinux) {
      return Result.failureCode(AppErrors.updateAndroidOnly);
    }

    Directory? extractDir;
    try {
      final tmpRoot = await getTemporaryDirectory();
      extractDir = Directory(
        p.join(tmpRoot.path, 'lukice_linux_update_${DateTime.now().millisecondsSinceEpoch}'),
      );
      await extractDir.create(recursive: true);

      final unzip = await Process.run(
        'unzip',
        ['-oq', zipFile.absolute.path, '-d', extractDir.path],
      );
      if (unzip.exitCode != 0) {
        return Result.failureCode(AppErrors.updateLinuxInstallFailed);
      }

      final binary = await _findLinuxBinary(extractDir);
      if (binary == null) {
        return Result.failureCode(AppErrors.updateLinuxInstallFailed);
      }
      final newBundle = binary.parent;
      await Process.run('chmod', ['+x', binary.path]);

      final targetBundle = linuxReleaseBundleDir();
      await targetBundle.parent.create(recursive: true);
      if (targetBundle.existsSync()) {
        final backup = Directory(
          '${targetBundle.path}.bak.${DateTime.now().millisecondsSinceEpoch}',
        );
        await targetBundle.rename(backup.path);
        // Keep only one previous backup: delete older .bak.* dirs asynchronously.
        unawaited(_pruneOldBundleBackups(targetBundle.parent));
      }

      // Prefer rename within same filesystem; fall back to copy.
      try {
        await newBundle.rename(targetBundle.path);
      } catch (_) {
        await _copyDirectory(newBundle, targetBundle);
      }

      final binaryPath = p.join(targetBundle.path, _linuxBinaryName);
      await Process.run('chmod', ['+x', binaryPath]);

      await _restartLinuxApp();
      // Give the new process a moment; then exit this one.
      Future<void>.delayed(const Duration(milliseconds: 800), () {
        exit(0);
      });
      return Result.success(null);
    } catch (error) {
      return Result.failure(
        '${AppErrors.warningOf(AppErrors.updateLinuxInstallFailed)} $error',
      );
    } finally {
      try {
        await extractDir?.delete(recursive: true);
      } catch (_) {}
    }
  }

  Future<File?> _findLinuxBinary(Directory root) async {
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is File && p.basename(entity.path) == _linuxBinaryName) {
        return entity;
      }
    }
    return null;
  }

  Future<void> _copyDirectory(Directory source, Directory target) async {
    await target.create(recursive: true);
    await for (final entity in source.list(recursive: true, followLinks: false)) {
      final relative = p.relative(entity.path, from: source.path);
      final destPath = p.join(target.path, relative);
      if (entity is Directory) {
        await Directory(destPath).create(recursive: true);
      } else if (entity is File) {
        await File(destPath).parent.create(recursive: true);
        await entity.copy(destPath);
      }
    }
  }

  Future<void> _pruneOldBundleBackups(Directory parent) async {
    try {
      final backups = <Directory>[];
      await for (final entity in parent.list()) {
        if (entity is Directory && p.basename(entity.path).startsWith('bundle.bak.')) {
          backups.add(entity);
        }
      }
      backups.sort((a, b) => b.path.compareTo(a.path));
      for (final old in backups.skip(1)) {
        await old.delete(recursive: true);
      }
    } catch (_) {}
  }

  Future<void> _restartLinuxApp() async {
    final home = Platform.environment['HOME'] ?? '';
    final runner = File(p.join(home, 'run_$_linuxBinaryName.sh'));
    if (runner.existsSync()) {
      await Process.start(
        'bash',
        [
          '-lc',
          'nohup setsid sg lp -c "${runner.path}" >/tmp/lukice3.log 2>&1 < /dev/null &',
        ],
        mode: ProcessStartMode.detached,
        environment: Platform.environment,
      );
      return;
    }

    final binary = File(p.join(linuxReleaseBundleDir().path, _linuxBinaryName));
    await Process.start(
      binary.path,
      const [],
      workingDirectory: linuxReleaseBundleDir().path,
      mode: ProcessStartMode.detached,
      environment: {
        ...Platform.environment,
        'LD_LIBRARY_PATH':
            '${linuxReleaseBundleDir().path}/lib:${Platform.environment['LD_LIBRARY_PATH'] ?? ''}',
      },
    );
  }

  /// Exposed for tests / UI that only need the API URL check.
  bool get isConfigured => AppConfig.isApiConfigured;
}
