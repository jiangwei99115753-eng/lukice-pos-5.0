import 'package:equatable/equatable.dart';

import '../../../domain/entities/auth_session_entity.dart';
import '../../../domain/entities/device_registration_entity.dart';

class AuthState extends Equatable {
  final bool isChecking;
  final bool isLoading;
  final AuthSessionEntity? session;
  final DeviceRegistrationEntity? registration;
  final String? error;
  final String? infoMessage;
  /// Device auth lock (failed-login lock), not account/password.
  final bool isDeviceLocked;
  final bool unlockRequestPending;
  /// Non-P9 hard lock: hide Sign in until admin unlocks.
  final bool hideSignIn;

  const AuthState({
    this.isChecking = false,
    this.isLoading = false,
    this.session,
    this.registration,
    this.error,
    this.infoMessage,
    this.isDeviceLocked = false,
    this.unlockRequestPending = false,
    this.hideSignIn = false,
  });

  bool get isAuthenticated => session != null;
  bool get isPendingApproval => registration?.status == DeviceApprovalStatus.pending;

  AuthState copyWith({
    bool? isChecking,
    bool? isLoading,
    AuthSessionEntity? session,
    DeviceRegistrationEntity? registration,
    String? error,
    String? infoMessage,
    bool? isDeviceLocked,
    bool? unlockRequestPending,
    bool? hideSignIn,
    bool clearSession = false,
    bool clearRegistration = false,
    bool clearError = false,
    bool clearInfo = false,
  }) {
    return AuthState(
      isChecking: isChecking ?? this.isChecking,
      isLoading: isLoading ?? this.isLoading,
      session: clearSession ? null : session ?? this.session,
      registration: clearRegistration ? null : registration ?? this.registration,
      error: clearError ? null : error ?? this.error,
      infoMessage: clearInfo ? null : infoMessage ?? this.infoMessage,
      isDeviceLocked: isDeviceLocked ?? this.isDeviceLocked,
      unlockRequestPending: unlockRequestPending ?? this.unlockRequestPending,
      hideSignIn: hideSignIn ?? this.hideSignIn,
    );
  }

  @override
  List<Object?> get props => [
        isChecking,
        isLoading,
        session,
        registration,
        error,
        infoMessage,
        isDeviceLocked,
        unlockRequestPending,
        hideSignIn,
      ];
}
