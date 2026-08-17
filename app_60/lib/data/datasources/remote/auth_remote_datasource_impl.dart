import '../../../core/services/network/apps_script_api_client.dart';
import '../../../domain/entities/device_profile_entity.dart';
import '../../models/auth_attempt_model.dart';
import '../../models/auth_session_model.dart';
import '../../models/device_profile_model.dart';
import '../../models/local_auth_credentials.dart';
import '../interfaces/auth_datasource.dart';

class AuthRemoteDatasourceImpl implements AuthRemoteDatasource {
  final AppsScriptApiClient _apiClient;

  AuthRemoteDatasourceImpl(this._apiClient);

  @override
  Future<AuthAttemptModel> authenticate({
    required String phone,
    required String password,
    required DeviceProfileEntity device,
    String? uiLocale,
  }) async {
    final data = await _apiClient.post({
      'action': 'authenticate',
      'phone': phone,
      'password': password,
      'device': DeviceProfileModel.fromEntity(device).toJson(),
      if (uiLocale != null && uiLocale.isNotEmpty) 'uiLocale': uiLocale,
    });

    return AuthAttemptModel.fromJson(data);
  }

  @override
  Future<AuthAttemptModel> checkRegistration({
    required String registrationId,
    required DeviceProfileEntity device,
    String? uiLocale,
  }) async {
    final data = await _apiClient.post({
      'action': 'checkRegistration',
      'registrationId': registrationId,
      'device': DeviceProfileModel.fromEntity(device).toJson(),
      if (uiLocale != null && uiLocale.isNotEmpty) 'uiLocale': uiLocale,
    });

    return AuthAttemptModel.fromJson(data);
  }

  @override
  Future<AuthSessionModel> validateSession({
    required String token,
    required DeviceProfileEntity device,
    String? uiLocale,
  }) async {
    final data = await _apiClient.post({
      'action': 'validateSession',
      'token': token,
      'device': DeviceProfileModel.fromEntity(device).toJson(),
      if (uiLocale != null && uiLocale.isNotEmpty) 'uiLocale': uiLocale,
    });

    return AuthSessionModel.fromJson(data['session'] as Map<String, dynamic>);
  }

  @override
  Future<DeviceAuthLockState> checkDeviceAuthLock({
    required DeviceProfileEntity device,
  }) async {
    final data = await _apiClient.post({
      'action': 'checkDeviceAuthLock',
      'device': DeviceProfileModel.fromEntity(device).toJson(),
    });

    return _lockFromJson(data, device.id);
  }

  @override
  Future<DeviceAuthLockState> requestDeviceUnlock({
    required DeviceProfileEntity device,
  }) async {
    final data = await _apiClient.post({
      'action': 'requestDeviceUnlock',
      'device': DeviceProfileModel.fromEntity(device).toJson(),
    });

    return _lockFromJson(data, device.id);
  }

  DeviceAuthLockState _lockFromJson(Map<String, dynamic> data, String fallbackDeviceId) {
    return DeviceAuthLockState(
      deviceId: data['deviceId'] as String? ?? fallbackDeviceId,
      status: (data['locked'] == true) ? 'locked' : 'open',
      failCount: (data['failCount'] as num?)?.toInt() ?? 0,
      lockedAt: data['lockedAt'] is String && (data['lockedAt'] as String).isNotEmpty
          ? DateTime.tryParse(data['lockedAt'] as String)?.toUtc()
          : null,
      unlockRequestPending: data['unlockRequestPending'] == true,
      hideSignIn: data['hideSignIn'] == true,
      nonP9: data['nonP9'] == true,
    );
  }

  @override
  Future<void> signOut(String token) async {
    await _apiClient.post({
      'action': 'signOut',
      'token': token,
    });
  }

  @override
  Future<void> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
  }) async {
    await _apiClient.post({
      'action': 'changePassword',
      'token': token,
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
  }

  @override
  void reportClientError({
    required String code,
    String kind = 'clientError',
    String? phone,
    String? detail,
    DeviceProfileEntity? device,
  }) {
    _apiClient.reportClientError(
      code: code,
      kind: kind,
      phone: phone,
      detail: detail,
      device: device == null ? null : DeviceProfileModel.fromEntity(device).toJson(),
      appVersion: device?.appVersion,
    );
  }
}
