import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/entities/device_profile_entity.dart';
import '../../config/app_config.dart';

class DeviceInfoService {
  final DeviceInfoPlugin _deviceInfoPlugin;
  final SharedPreferences _sharedPreferences;

  DeviceInfoService({
    required DeviceInfoPlugin deviceInfoPlugin,
    required SharedPreferences sharedPreferences,
  })  : _deviceInfoPlugin = deviceInfoPlugin,
        _sharedPreferences = sharedPreferences;

  Future<DeviceProfileEntity> getDeviceProfile() async {
    final installId = await _getOrCreateInstallId();
    final deviceData = (await _deviceInfoPlugin.deviceInfo).data;
    final packageInfo = await PackageInfo.fromPlatform();
    final platform = _platformName();
    final manufacturer = _firstValue(deviceData, const ['manufacturer', 'brand', 'systemManufacturer']) ?? 'Unknown';
    final model = _firstValue(deviceData, const ['model', 'productName', 'machine', 'computerName']) ?? 'Unknown';
    final operatingSystem = _firstValue(
            deviceData, const ['version.release', 'systemVersion', 'displayVersion', 'prettyName', 'osRelease']) ??
        Platform.operatingSystemVersion;
    final fingerprint = '$installId|$platform|$manufacturer|$model';
    final deviceId = sha256.convert(utf8.encode(fingerprint)).toString();

    return DeviceProfileEntity(
      id: deviceId,
      installId: installId,
      platform: platform,
      manufacturer: manufacturer,
      model: model,
      operatingSystem: operatingSystem,
      appVersion: '${packageInfo.version}+${packageInfo.buildNumber}',
    );
  }

  Future<String> _getOrCreateInstallId() async {
    final saved = _sharedPreferences.getString(AppConfig.installIdKey);
    if (saved != null && saved.isNotEmpty) {
      return saved;
    }

    final installId = const Uuid().v4();
    await _sharedPreferences.setString(AppConfig.installIdKey, installId);
    return installId;
  }

  String? _firstValue(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = _readNestedValue(data, key);
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString();
      }
    }

    return null;
  }

  Object? _readNestedValue(Map<String, dynamic> data, String key) {
    final segments = key.split('.');
    Object? value = data;

    for (final segment in segments) {
      if (value is! Map) {
        return null;
      }

      value = value[segment];
    }

    return value;
  }

  String _platformName() => Platform.operatingSystem;
}
