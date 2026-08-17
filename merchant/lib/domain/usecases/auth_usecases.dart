import '../../core/common/result.dart';
import '../entities/auth_attempt_entity.dart';
import '../repositories/auth_repository.dart';
import 'params/change_password_params.dart';
import 'params/no_param.dart';
import 'params/sign_in_params.dart';
import 'usecase.dart';

class RestoreAuthUsecase extends Usecase<Result<AuthAttemptEntity?>, NoParam> {
  final AuthRepository _repository;

  RestoreAuthUsecase(this._repository);

  @override
  Future<Result<AuthAttemptEntity?>> call(NoParam params) {
    return _repository.restore();
  }
}

class SignInUsecase extends Usecase<Result<AuthAttemptEntity>, SignInParams> {
  final AuthRepository _repository;

  SignInUsecase(this._repository);

  @override
  Future<Result<AuthAttemptEntity>> call(SignInParams params) {
    return _repository.signIn(phone: params.phone, password: params.password);
  }
}

class CheckRegistrationUsecase extends Usecase<Result<AuthAttemptEntity>, NoParam> {
  final AuthRepository _repository;

  CheckRegistrationUsecase(this._repository);

  @override
  Future<Result<AuthAttemptEntity>> call(NoParam params) {
    return _repository.checkRegistration();
  }
}

class ChangePasswordUsecase extends Usecase<Result<void>, ChangePasswordParams> {
  final AuthRepository _repository;

  ChangePasswordUsecase(this._repository);

  @override
  Future<Result<void>> call(ChangePasswordParams params) {
    return _repository.changePassword(
      currentPassword: params.currentPassword,
      newPassword: params.newPassword,
    );
  }
}

class SignOutUsecase extends Usecase<Result<void>, NoParam> {
  final AuthRepository _repository;

  SignOutUsecase(this._repository);

  @override
  Future<Result<void>> call(NoParam params) {
    return _repository.signOut();
  }
}
