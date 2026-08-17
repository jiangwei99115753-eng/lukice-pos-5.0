import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/common/result.dart';
import '../../core/l10n/app_locale.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_error_codes.dart';
import '../../core/services/billing/billing_local_guard.dart';
import '../../core/services/database/local_business_data_wiper.dart';
import '../../core/services/device/device_info_service.dart';
import '../../core/services/report/company_full_report_cache.dart';
import '../../domain/entities/auth_attempt_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/interfaces/auth_datasource.dart';
import '../models/auth_session_model.dart';
import '../models/device_registration_model.dart';
import '../models/local_auth_credentials.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDatasource _localDatasource;
  final AuthRemoteDatasource _remoteDatasource;
  final DeviceInfoService _deviceInfoService;
  final BillingLocalGuard _billingGuard;
  final LocalBusinessDataWiper _businessDataWiper;
  final SharedPreferences _sharedPreferences;

  AuthRepositoryImpl({
    required AuthLocalDatasource localDatasource,
    required AuthRemoteDatasource remoteDatasource,
    required DeviceInfoService deviceInfoService,
    required SharedPreferences sharedPreferences,
    required LocalBusinessDataWiper businessDataWiper,
  })  : _localDatasource = localDatasource,
        _remoteDatasource = remoteDatasource,
        _deviceInfoService = deviceInfoService,
        _billingGuard = BillingLocalGuard(sharedPreferences),
        _businessDataWiper = businessDataWiper,
        _sharedPreferences = sharedPreferences;

  @override
  Future<Result<AuthAttemptEntity?>> restore() async {
    try {
      final device = await _deviceInfoService.getDeviceProfile();
      final localSession = await _localDatasource.getSession();

      if (localSession != null) {
        if (localSession.device.id != device.id) {
          await _localDatasource.clearSession();
          return Result.success(null);
        }

        if (localSession.isExpired || localSession.hasClockRollback) {
          final support = localSession.supportWhatsapp.trim();
          await _localDatasource.clearSession();
          return Result.failure(
            support.isEmpty ? 'Offline authorization expired. Sign in online again.' : 'Offline authorization expired. Sign in online again or contact $support on WhatsApp.',
          );
        }

        final billingDeny = _billingGuard.denyReason(localSession);
        if (billingDeny == AppErrors.billingClockTamper.code) {
          await _localDatasource.clearSession();
          return Result.failure(AppErrors.warningFrom(billingDeny));
        }

        if (!AppConfig.isApiConfigured) {
          await _billingGuard.touch(localSession);
          return Result.success(AuthAttemptEntity(session: localSession));
        }

        // Fast path: enter POS from local session; server reconcile in background.
        await _billingGuard.touch(localSession);
        return Result.success(AuthAttemptEntity(session: localSession));
      }

      final pendingRegistration = await _localDatasource.getPendingRegistration();
      if (pendingRegistration == null) {
        return Result.success(null);
      }

      if (pendingRegistration.deviceId != device.id) {
        await _localDatasource.clearPendingRegistration();
        return Result.success(null);
      }

      if (!AppConfig.isApiConfigured) {
        return Result.success(AuthAttemptEntity(registration: pendingRegistration));
      }

      return await _checkRegistration(
        device.id,
        pendingRegistration.registrationId,
        offlineFallback: AuthAttemptEntity(registration: pendingRegistration),
      );
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  @override
  Future<Result<AuthAttemptEntity?>> refreshSession() async {
    try {
      final device = await _deviceInfoService.getDeviceProfile();
      final localSession = await _localDatasource.getSession();
      if (localSession == null) {
        return Result.success(null);
      }
      if (localSession.device.id != device.id) {
        await _localDatasource.clearSession();
        return Result.success(null);
      }
      if (localSession.isExpired || localSession.hasClockRollback) {
        final support = localSession.supportWhatsapp.trim();
        await _localDatasource.clearSession();
        return Result.failure(
          support.isEmpty
              ? 'Offline authorization expired. Sign in online again.'
              : 'Offline authorization expired. Sign in online again or contact $support on WhatsApp.',
        );
      }

      final billingDeny = _billingGuard.denyReason(localSession);
      if (billingDeny == AppErrors.billingClockTamper.code) {
        await _localDatasource.clearSession();
        return Result.failure(AppErrors.warningFrom(billingDeny));
      }

      if (!AppConfig.isApiConfigured) {
        await _billingGuard.touch(localSession);
        return Result.success(AuthAttemptEntity(session: localSession));
      }

      try {
        final refreshedSession = await _remoteDatasource.validateSession(
          token: localSession.token,
          device: device,
          uiLocale: _reportedUiLocale(),
        );
        final refreshedDeny = _billingGuard.denyReason(refreshedSession);
        if (refreshedDeny == AppErrors.billingClockTamper.code) {
          await _localDatasource.clearSession();
          return Result.failure(AppErrors.warningFrom(refreshedDeny));
        }
        await _localDatasource.saveSession(refreshedSession);
        await _billingGuard.touch(refreshedSession);
        return Result.success(AuthAttemptEntity(session: refreshedSession));
      } on StateError catch (error) {
        await _localDatasource.clearSession();
        return Result.failure(error.message);
      } catch (error) {
        if (_isOfflineError(error)) {
          await _billingGuard.touch(localSession);
          return Result.success(AuthAttemptEntity(session: localSession));
        }
        // Transient network: keep current session, retry on next launch.
        return Result.success(AuthAttemptEntity(session: localSession));
      }
    } catch (error) {
      return Result.failure(error.toString());
    }
  }

  @override
  Future<Result<AuthAttemptEntity>> signIn({
    required String phone,
    required String password,
  }) async {
    try {
      final device = await _deviceInfoService.getDeviceProfile();

      // Device locked locally → only probe Google unlock, never full authenticate while locked.
      final localLock = await _localDatasource.getDeviceAuthLock();
      if (localLock != null && localLock.isLocked && localLock.deviceId == device.id) {
        if (!AppConfig.isApiConfigured) {
          return Result.failure(AppErrors.warningOf(AppErrors.deviceAuthLocked));
        }
        try {
          final remoteLock = await _remoteDatasource.checkDeviceAuthLock(device: device);
          if (remoteLock.isLocked) {
            await _localDatasource.saveDeviceAuthLock(remoteLock);
            return Result.failure(AppErrors.warningOf(AppErrors.deviceAuthLocked));
          }
          await _localDatasource.clearDeviceAuthLock();
        } on StateError catch (error) {
          final code = AppErrors.normalize(error.message);
          if (code == AppErrors.deviceAuthLocked.code) {
            return Result.failure(AppErrors.warningOf(AppErrors.deviceAuthLocked));
          }
          return Result.failure(_message(error));
        } catch (error) {
          return Result.failure(_message(error));
        }
      }

      // Known device: same phone must match local password (00124).
      // Different phone / install fingerprint → wipe leftover ledgers then continue.
      final previousSession = await _localDatasource.getSession();
      final credentials = await _localDatasource.getLocalCredentials();
      if (credentials != null) {
        if (credentials.deviceId != device.id) {
          // Reinstall / new fingerprint → drop stale credentials + business data.
          await _prepareAccountSwitch();
        } else if (!credentials.samePhone(phone)) {
          // Explicit account switch on this device.
          await _prepareAccountSwitch();
        } else if (!credentials.matches(
          phone: phone,
          password: password,
          deviceId: device.id,
        )) {
          _remoteDatasource.reportClientError(
            code: AppErrors.localCredentialsMismatch.code,
            kind: 'localCredentialsMismatch',
            phone: phone,
            detail: 'local password/device mismatch',
            device: device,
          );
          return Result.failure(AppErrors.warningOf(AppErrors.localCredentialsMismatch));
        }
      }

      final attempt = await _remoteDatasource.authenticate(
        phone: phone,
        password: password,
        device: device,
        uiLocale: _reportedUiLocale(),
      );

      final newUserId = attempt.session?.user.id;
      final previousUserId = previousSession?.user.id;
      if (previousUserId != null &&
          newUserId != null &&
          previousUserId != newUserId) {
        // Another user still had a local session (e.g. expired) — wipe leftovers.
        await _businessDataWiper.wipeAll();
        await CompanyFullReportCache.clearAll(_sharedPreferences);
      }

      await _persistAttempt(attempt);
      await _localDatasource.saveLocalCredentials(
        LocalAuthCredentials.create(
          phone: attempt.session?.user.phone ?? attempt.registration?.phone ?? phone.trim(),
          deviceId: device.id,
          password: password,
        ),
      );
      await _localDatasource.clearDeviceAuthLock();
      return Result.success(attempt);
    } catch (error) {
      await _syncDeviceLockFromError(error);
      final code = AppErrors.normalize(
        error is StateError ? error.message : error.toString(),
      );
      if (code == AppErrors.deviceMismatch.code ||
          code == AppErrors.nonP9DeviceLocked.code ||
          code == AppErrors.deviceAuthLocked.code ||
          code == AppErrors.localCredentialsMismatch.code) {
        try {
          final snapshot = await _deviceInfoService.getDeviceProfile();
          _remoteDatasource.reportClientError(
            code: code,
            kind: 'authFail',
            phone: phone,
            detail: error.toString(),
            device: snapshot,
          );
        } catch (_) {}
      }
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<AuthAttemptEntity>> checkRegistration() async {
    try {
      final pendingRegistration = await _localDatasource.getPendingRegistration();
      if (pendingRegistration == null) {
        return Result.failure('No pending device registration.');
      }

      final device = await _deviceInfoService.getDeviceProfile();
      if (pendingRegistration.deviceId != device.id) {
        await _localDatasource.clearPendingRegistration();
        return Result.failure('Device info changed. Sign in again and request binding.');
      }

      return await _checkRegistration(device.id, pendingRegistration.registrationId);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<void>> requestDeviceUnlock() async {
    try {
      if (!AppConfig.isApiConfigured) {
        return Result.failure('Google Apps Script URL is not configured.');
      }
      final device = await _deviceInfoService.getDeviceProfile();
      final lock = await _remoteDatasource.requestDeviceUnlock(device: device);
      if (!lock.isLocked) {
        await _localDatasource.clearDeviceAuthLock();
        return Result.success(null);
      }
      await _localDatasource.saveDeviceAuthLock(lock);
      return Result.success(null);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<bool>> refreshDeviceAuthLock() async {
    try {
      if (!AppConfig.isApiConfigured) {
        return Result.failure('Google Apps Script URL is not configured.');
      }
      final device = await _deviceInfoService.getDeviceProfile();
      final lock = await _remoteDatasource.checkDeviceAuthLock(device: device);
      if (lock.isLocked) {
        await _localDatasource.saveDeviceAuthLock(lock);
        return Result.success(false);
      }
      await _localDatasource.clearDeviceAuthLock();
      return Result.success(true);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      if (!AppConfig.isApiConfigured) {
        return Result.failure('Google Apps Script URL is not configured.');
      }

      final session = await _localDatasource.getSession();
      if (session == null || session.isExpired) {
        return Result.failure('Please sign in.');
      }

      if (newPassword.trim().length < 6) {
        return Result.failure('New password must be at least 6 characters.');
      }

      await _remoteDatasource.changePassword(
        token: session.token,
        currentPassword: currentPassword,
        newPassword: newPassword.trim(),
      );

      final existing = await _localDatasource.getLocalCredentials();
      if (existing != null && existing.deviceId == session.device.id) {
        await _localDatasource.saveLocalCredentials(
          existing.withPassword(newPassword.trim()),
        );
      } else {
        await _localDatasource.saveLocalCredentials(
          LocalAuthCredentials.create(
            phone: session.user.phone,
            deviceId: session.device.id,
            password: newPassword.trim(),
          ),
        );
      }
      return Result.success(null);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      final session = await _localDatasource.getSession();
      if (session != null && AppConfig.isApiConfigured) {
        try {
          await _remoteDatasource.signOut(session.token);
        } catch (_) {
          // Local sign-out must still succeed when the server is unavailable.
        }
      }

      await _localDatasource.clearSession();
      await _localDatasource.clearPendingRegistration();
      await CompanyFullReportCache.clearAll(_sharedPreferences);
      // Keep local credentials + device lock so re-login stays offline-gated.
      return Result.success(null);
    } catch (error) {
      return Result.failure(_message(error));
    }
  }

  Future<Result<AuthAttemptEntity>> _checkRegistration(
    String deviceId,
    String registrationId, {
    AuthAttemptEntity? offlineFallback,
  }) async {
    try {
      final device = await _deviceInfoService.getDeviceProfile();
      if (device.id != deviceId) {
        return Result.failure('Device info changed. Request binding again.');
      }

      final attempt = await _remoteDatasource.checkRegistration(
        registrationId: registrationId,
        device: device,
        uiLocale: _reportedUiLocale(),
      );
      await _persistAttempt(attempt);
      return Result.success(attempt);
    } catch (error) {
      if (offlineFallback != null && _isOfflineError(error)) {
        return Result.success(offlineFallback);
      }

      return Result.failure(_message(error));
    }
  }

  Future<void> _prepareAccountSwitch() async {
    await _businessDataWiper.wipeAll();
    await _localDatasource.clearSession();
    await _localDatasource.clearLocalCredentials();
    await _localDatasource.clearPendingRegistration();
    await CompanyFullReportCache.clearAll(_sharedPreferences);
  }

  Future<void> _persistAttempt(AuthAttemptEntity attempt) async {
    final session = attempt.session;
    if (session != null) {
      final deny = _billingGuard.denyReason(session);
      if (deny == AppErrors.billingClockTamper.code) {
        await _localDatasource.clearSession();
        throw StateError(AppErrors.warningFrom(deny));
      }
      await _localDatasource.saveSession(AuthSessionModel.fromEntity(session));
      await _billingGuard.touch(session);
      return;
    }

    final registration = attempt.registration;
    if (registration != null) {
      await _localDatasource.savePendingRegistration(
        DeviceRegistrationModel.fromEntity(registration),
      );
    }
  }

  Future<void> _syncDeviceLockFromError(Object error) async {
    final code = AppErrors.normalize(_message(error));
    if (code != AppErrors.deviceAuthLocked.code && code != AppErrors.nonP9DeviceLocked.code) {
      return;
    }
    try {
      final device = await _deviceInfoService.getDeviceProfile();
      await _localDatasource.saveDeviceAuthLock(
        DeviceAuthLockState(
          deviceId: device.id,
          status: 'locked',
          failCount: 0,
          lockedAt: DateTime.now().toUtc(),
          hideSignIn: code == AppErrors.nonP9DeviceLocked.code,
          nonP9: code == AppErrors.nonP9DeviceLocked.code,
        ),
      );
    } catch (_) {
      // Best-effort local lock persistence.
    }
  }

  String _reportedUiLocale() =>
      AppLocale.fromCode(_sharedPreferences.getString(LocalePrefs.ui)).languageCode;

  bool _isOfflineError(Object error) {
    return error is SocketException || error is TimeoutException || error is http.ClientException;
  }

  String _message(Object error) {
    if (error is StateError) {
      return error.message;
    }

    if (_isOfflineError(error)) {
      return 'Cannot reach the server. Check your network and try again.';
    }

    return error.toString();
  }
}
