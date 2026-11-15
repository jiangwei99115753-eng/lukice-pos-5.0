import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/app_providers.dart';
import '../../../core/errors/app_error_codes.dart';
import '../../../data/models/auth_session_model.dart';
import '../../../domain/entities/app_user_entity.dart';
import '../../../domain/entities/auth_attempt_entity.dart';
import '../../../domain/usecases/auth_usecases.dart';
import '../../../domain/usecases/params/no_param.dart';
import '../../../domain/usecases/params/sign_in_params.dart';
import '../locale/locale_notifier.dart';
import 'auth_state.dart';

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

const _superAdminPosModePrefsKey = 'super_admin_pos_mode';

class AuthNotifier extends Notifier<AuthState> {
  int _localFailCount = 0;
  DateTime? _loginCooldownUntil;
  Timer? _approvalPoll;

  @override
  AuthState build() {
    ref.onDispose(() {
      _approvalPoll?.cancel();
      _approvalPoll = null;
    });
    Future.microtask(_initialize);
    return const AuthState(isChecking: true);
  }

  Future<void> _initialize() async {
    final repository = ref.read(authRepositoryProvider);
    final result = await RestoreAuthUsecase(repository).call(const NoParam());

    if (result.isFailure) {
      state = AuthState(error: result.error);
      await _hydrateLocalDeviceLock();
      return;
    }

    final attempt = result.data;
    if (attempt == null) {
      state = const AuthState();
      await _hydrateLocalDeviceLock();
      return;
    }

    await _applyAttempt(attempt);
    if (attempt.session != null) {
      unawaited(_refreshSessionInBackground());
    }
  }

  Future<void> _refreshSessionInBackground() async {
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.refreshSession();
    if (result.isFailure) {
      state = AuthState(error: result.error);
      await _hydrateLocalDeviceLock();
      return;
    }

    final attempt = result.data;
    if (attempt == null) {
      if (state.isAuthenticated) {
        state = const AuthState();
        await _hydrateLocalDeviceLock();
      }
      return;
    }

    if (attempt.session != null) {
      await _applyAttempt(attempt);
    }
  }

  /// Renew cloud session when online (sync / resume). Returns false if signed out.
  Future<bool> refreshSessionIfOnline() async {
    if (state.session == null) {
      return false;
    }

    final repository = ref.read(authRepositoryProvider);
    final result = await repository.refreshSession();

    if (result.isFailure) {
      if (AppErrors.isSessionExpiredCode(result.error)) {
        await onSessionExpiredFromCloud();
      }
      return false;
    }

    final attempt = result.data;
    if (attempt == null || attempt.session == null) {
      await onSessionExpiredFromCloud();
      return false;
    }

    await _applyAttempt(attempt);
    return true;
  }

  Future<void> onSessionExpiredFromCloud() async {
    await ref.read(authLocalDatasourceProvider).clearSession();
    state = AuthState(error: AppErrors.warningOf(AppErrors.sessionExpired));
  }

  Future<void> _hydrateLocalDeviceLock() async {
    try {
      final lock = await ref.read(authLocalDatasourceProvider).getDeviceAuthLock();
      if (lock != null && lock.isLocked) {
        state = state.copyWith(
          isDeviceLocked: true,
          unlockRequestPending: lock.unlockRequestPending,
          hideSignIn: lock.hideSignIn || lock.nonP9,
        );
      }
    } catch (_) {
      // ignore
    }
  }

  Future<bool> signIn({
    required String phone,
    required String password,
    PosMode? preferredPosMode,
  }) async {
    if (state.hideSignIn) {
      state = state.copyWith(
        isLoading: false,
        error: AppErrors.warningOf(AppErrors.nonP9DeviceLocked),
        isDeviceLocked: true,
      );
      return false;
    }

    final now = DateTime.now();
    if (_loginCooldownUntil != null && now.isBefore(_loginCooldownUntil!)) {
      state = state.copyWith(
        isLoading: false,
        error: AppErrors.warningOf(AppErrors.loginTemporarilyLocked),
        clearInfo: true,
      );
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);

    final repository = ref.read(authRepositoryProvider);
    final result = await SignInUsecase(repository).call(
      SignInParams(
        phone: phone.trim(),
        password: password,
      ),
    );

    if (result.isFailure) {
      _onLocalLoginFailure(result.error);
      final code = AppErrors.normalize(result.error);
      final hardNonP9 = code == AppErrors.nonP9DeviceLocked.code;
      state = state.copyWith(
        isLoading: false,
        error: result.error,
        isDeviceLocked: hardNonP9 ||
            code == AppErrors.deviceAuthLocked.code ||
            code == AppErrors.deviceStillLocked.code ||
            state.isDeviceLocked,
        hideSignIn: hardNonP9 || state.hideSignIn,
      );
      return false;
    }

    _localFailCount = 0;
    _loginCooldownUntil = null;
    await _applyAttempt(
      result.data!,
      preferredPosMode: preferredPosMode,
    );
    return true;
  }

  /// Ask admin to unlock **this device** (not password reset).
  Future<void> requestDeviceUnlock() async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.requestDeviceUnlock();

    if (result.isFailure) {
      state = state.copyWith(
        isLoading: false,
        error: result.error,
        isDeviceLocked: true,
      );
      return;
    }

    final stillLocked = await ref.read(authLocalDatasourceProvider).getDeviceAuthLock();
    if (stillLocked == null || !stillLocked.isLocked) {
      _loginCooldownUntil = null;
      _localFailCount = 0;
      state = state.copyWith(
        isLoading: false,
        isDeviceLocked: false,
        unlockRequestPending: false,
        hideSignIn: false,
        infoMessage: ref.read(appStringsProvider).deviceUnlockedCanSignIn,
        clearError: true,
      );
      return;
    }

    state = state.copyWith(
      isLoading: false,
      isDeviceLocked: true,
      unlockRequestPending: true,
      hideSignIn: stillLocked.hideSignIn || stillLocked.nonP9,
      infoMessage: AppErrors.warningOf(AppErrors.deviceUnlockRequested),
      clearError: true,
    );
  }

  /// After admin puts *** in _DeviceAuthLocks.unlockMarker (same as Devices approval).
  Future<void> checkDeviceUnlockStatus() async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    final repository = ref.read(authRepositoryProvider);
    final result = await repository.refreshDeviceAuthLock();

    if (result.isFailure) {
      state = state.copyWith(
        isLoading: false,
        error: result.error,
        isDeviceLocked: true,
      );
      return;
    }

    if (result.data == true) {
      _loginCooldownUntil = null;
      _localFailCount = 0;
      state = state.copyWith(
        isLoading: false,
        isDeviceLocked: false,
        unlockRequestPending: false,
        hideSignIn: false,
        infoMessage: ref.read(appStringsProvider).deviceUnlockedCanSignIn,
        clearError: true,
      );
      return;
    }

    final lock = await ref.read(authLocalDatasourceProvider).getDeviceAuthLock();
    state = state.copyWith(
      isLoading: false,
      isDeviceLocked: true,
      unlockRequestPending: true,
      hideSignIn: lock?.hideSignIn == true || lock?.nonP9 == true,
      error: AppErrors.warningOf(AppErrors.deviceStillLocked),
    );
  }

  void _onLocalLoginFailure(String? error) {
    final code = AppErrors.normalize(error);
    if (code == AppErrors.deviceAuthLocked.code || code == AppErrors.nonP9DeviceLocked.code) {
      _loginCooldownUntil = DateTime.now().add(const Duration(minutes: 5));
      return;
    }
    if (code == AppErrors.localCredentialsMismatch.code) {
      _localFailCount += 1;
      if (_localFailCount >= 5) {
        _loginCooldownUntil = DateTime.now().add(const Duration(seconds: 30));
      }
      return;
    }
    if (code == AppErrors.loginTemporarilyLocked.code ||
        code == AppErrors.tooManyRequests.code) {
      _loginCooldownUntil = DateTime.now().add(const Duration(minutes: 2));
      return;
    }

    _localFailCount += 1;
    if (_localFailCount >= 5) {
      _loginCooldownUntil = DateTime.now().add(const Duration(seconds: 60));
    } else if (_localFailCount >= 3) {
      _loginCooldownUntil = DateTime.now().add(const Duration(seconds: 15));
    }
  }

  Future<void> checkRegistration({bool silent = false}) async {
    if (!silent) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    final repository = ref.read(authRepositoryProvider);
    final result = await CheckRegistrationUsecase(repository).call(const NoParam());

    if (result.isFailure) {
      if (silent) return;
      state = state.copyWith(isLoading: false, error: result.error);
      return;
    }

    await _applyAttempt(result.data!);
  }

  Future<void> signOut() async {
    _stopApprovalPoll();
    state = state.copyWith(isLoading: true, clearError: true);

    final repository = ref.read(authRepositoryProvider);
    final result = await SignOutUsecase(repository).call(const NoParam());

    state = AuthState(error: result.error);
  }

  void _syncApprovalPoll() {
    if (!state.isPendingApproval) {
      _stopApprovalPoll();
      return;
    }
    _approvalPoll ??= Timer.periodic(const Duration(seconds: 4), (_) {
      if (!state.isPendingApproval || state.isLoading) return;
      checkRegistration(silent: true);
    });
  }

  void _stopApprovalPoll() {
    _approvalPoll?.cancel();
    _approvalPoll = null;
  }

  void clearError() {
    state = state.copyWith(clearError: true, clearInfo: true);
  }

  /// POS admin only: switch retail ↔ restaurant for this session (no re-login).
  /// Merchant admin / staff mode comes from Users.posMode.
  Future<void> setAdminPosMode(PosMode mode) async {
    final session = state.session;
    if (session == null || !session.user.isPosAdmin) {
      return;
    }
    if (_isSuperAdmin(session.user)) {
      await _persistSuperAdminPosMode(mode);
    }
    final updated = session.copyWith(user: session.user.copyWith(posMode: mode));
    await ref.read(authLocalDatasourceProvider).saveSession(
          AuthSessionModel.fromEntity(updated),
        );
    state = state.copyWith(session: updated);
  }

  Future<void> _applyAttempt(
    AuthAttemptEntity attempt, {
    PosMode? preferredPosMode,
  }) async {
    var session = attempt.session;
    if (session == null) {
      state = AuthState(registration: attempt.registration);
      _syncApprovalPoll();
      return;
    }
    _stopApprovalPoll();

    if (_isSuperAdmin(session.user)) {
      final mode = preferredPosMode ?? await _readSuperAdminPosMode() ?? session.user.posMode;
      if (preferredPosMode != null) {
        await _persistSuperAdminPosMode(preferredPosMode);
      }
      if (mode != session.user.posMode) {
        session = session.copyWith(user: session.user.copyWith(posMode: mode));
        await ref.read(authLocalDatasourceProvider).saveSession(
              AuthSessionModel.fromEntity(session),
            );
      }
    }

    state = AuthState(session: session);
  }

  bool _isSuperAdmin(AppUserEntity user) {
    return user.isPosAdmin;
  }

  Future<PosMode?> _readSuperAdminPosMode() async {
    final raw = ref.read(sharedPreferencesProvider).getString(_superAdminPosModePrefsKey);
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    return PosMode.fromJson(raw);
  }

  Future<void> _persistSuperAdminPosMode(PosMode mode) async {
    await ref.read(sharedPreferencesProvider).setString(
          _superAdminPosModePrefsKey,
          mode.jsonValue,
        );
  }
}
