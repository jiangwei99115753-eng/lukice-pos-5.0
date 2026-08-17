import '../../core/common/result.dart';
import '../entities/auth_attempt_entity.dart';

abstract class AuthRepository {
  Future<Result<AuthAttemptEntity?>> restore();

  /// Reconcile saved session with server after UI is up. Offline → keep local.
  Future<Result<AuthAttemptEntity?>> refreshSession();

  Future<Result<AuthAttemptEntity>> signIn({
    required String phone,
    required String password,
  });

  Future<Result<AuthAttemptEntity>> checkRegistration();

  /// Request admin unlock for this **device** (not password reset).
  Future<Result<void>> requestDeviceUnlock();

  /// Probe whether Google has unlocked this device.
  Future<Result<bool>> refreshDeviceAuthLock();

  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<Result<void>> signOut();
}
