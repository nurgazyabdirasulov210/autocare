import '../../../core/base/result.dart';
import 'app_user.dart';
import 'auth_repository.dart';

class GetCurrentUserUseCase implements UseCase<AppUser?, NoParams> {
  GetCurrentUserUseCase(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<AppUser?>> call(NoParams params) => repository.currentUser();
}

class SignInUseCase
    implements UseCase<AppUser?, ({String email, String password})> {
  SignInUseCase(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<AppUser?>> call(({String email, String password}) params) =>
      repository.signIn(params.email, params.password);
}

class RegisterUseCase
    implements UseCase<AppUser?, ({String email, String password})> {
  RegisterUseCase(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<AppUser?>> call(({String email, String password}) params) =>
      repository.register(params.email, params.password);
}

class GoogleSignInUseCase implements UseCase<AppUser?, NoParams> {
  GoogleSignInUseCase(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<AppUser?>> call(NoParams params) =>
      repository.signInWithGoogle();
}

class SendCodeUseCase implements UseCase<String, String> {
  SendCodeUseCase(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<String>> call(String params) => repository.sendCode(params);
}

class VerifyCodeUseCase
    implements UseCase<AppUser?, ({String id, String code})> {
  VerifyCodeUseCase(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<AppUser?>> call(({String id, String code}) params) =>
      repository.verifyCode(params.id, params.code);
}

class UpdateProfileUseCase implements UseCase<AppUser, AppUser> {
  UpdateProfileUseCase(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<AppUser>> call(AppUser params) =>
      repository.updateProfile(params);
}

class SignOutUseCase implements UseCase<void, NoParams> {
  SignOutUseCase(this.repository);
  final AuthRepository repository;

  @override
  Future<Result<void>> call(NoParams params) => repository.signOut();
}
