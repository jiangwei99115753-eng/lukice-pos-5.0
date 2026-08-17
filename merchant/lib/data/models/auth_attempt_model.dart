import '../../domain/entities/auth_attempt_entity.dart';
import 'auth_session_model.dart';
import 'device_registration_model.dart';

class AuthAttemptModel extends AuthAttemptEntity {
  const AuthAttemptModel({
    super.session,
    super.registration,
  });

  factory AuthAttemptModel.fromJson(Map<String, dynamic> json) {
    final sessionJson = json['session'];
    final registrationJson = json['registration'];

    return AuthAttemptModel(
      session: sessionJson is Map<String, dynamic> ? AuthSessionModel.fromJson(sessionJson) : null,
      registration:
          registrationJson is Map<String, dynamic> ? DeviceRegistrationModel.fromJson(registrationJson) : null,
    );
  }
}
