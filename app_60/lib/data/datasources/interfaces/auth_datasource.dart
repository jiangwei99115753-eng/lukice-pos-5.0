import '../../../domain/entities/device_profile_entity.dart';
import '../../models/auth_attempt_model.dart';
import '../../models/auth_session_model.dart';
import '../../models/device_registration_model.dart';
import '../../models/local_auth_credentials.dart';

abstract class AuthLocalDatasource {
  Future<AuthSessionModel?> getSession();
  Future<void> saveSession(AuthSessionModel session);
  Future<void> clearSession();
  Future<DeviceRegistrationModel?> getPendingRegistration();
  Future<void> savePendingRegistration(DeviceRegistrationModel registration);
  Future<void> clearPendingRegistration();

  Future<LocalAuthCredentials?> getLocalCredentials();
  Future<void> saveLocalCredentials(LocalAuthCredentials credentials);
  Future<void> clearLocalCredentials();

  Future<DeviceAuthLockState?> getDeviceAuthLock();
  Future<void> saveDeviceAuthLock(DeviceAuthLockState lock);
  Future<void> clearDeviceAuthLock();
}

abstract class AuthRemoteDatasource {
  Future<AuthAttemptModel> authenticate({
    required String phone,
    required String password,
    required DeviceProfileEntity device,
    String? uiLocale,
  });

  Future<AuthAttemptModel> checkRegistration({
    required String registrationId,
    required DeviceProfileEntity device,
    String? uiLocale,
  });

  Future<AuthSessionModel> validateSession({
    required String token,
    required DeviceProfileEntity device,
    String? uiLocale,
  });

  Future<DeviceAuthLockState> checkDeviceAuthLock({
    required DeviceProfileEntity device,
  });

  Future<DeviceAuthLockState> requestDeviceUnlock({
    required DeviceProfileEntity device,
  });

  Future<void> signOut(String token);

  Future<void> changePassword({
    required String token,
    required String currentPassword,
    required String newPassword,
  });

  void reportClientError({
    required String code,
    String kind = 'clientError',
    String? phone,
    String? detail,
    DeviceProfileEntity? device,
  });
}
