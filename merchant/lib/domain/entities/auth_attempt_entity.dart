import 'package:equatable/equatable.dart';

import 'auth_session_entity.dart';
import 'device_registration_entity.dart';

class AuthAttemptEntity extends Equatable {
  final AuthSessionEntity? session;
  final DeviceRegistrationEntity? registration;

  const AuthAttemptEntity({
    this.session,
    this.registration,
  }) : assert(session != null || registration != null);

  bool get isAuthenticated => session != null;

  @override
  List<Object?> get props => [session, registration];
}
