import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/base/base_state.dart';
import '../../../core/base/result.dart';
import '../domain/app_user.dart';
import '../domain/auth_use_cases.dart';

class AuthCubit extends Cubit<BaseState<AppUser?>> {
  AuthCubit(
    this._current,
    this._signIn,
    this._register,
    this._google,
    this._sendCode,
    this._verify,
    this._updateProfile,
    this._signOut,
  ) : super(const Initial());

  final GetCurrentUserUseCase _current;
  final SignInUseCase _signIn;
  final RegisterUseCase _register;
  final GoogleSignInUseCase _google;
  final SendCodeUseCase _sendCode;
  final VerifyCodeUseCase _verify;
  final UpdateProfileUseCase _updateProfile;
  final SignOutUseCase _signOut;

  Future<void> _run(Future<Result<AppUser?>> Function() action) async {
    emit(const Loading());
    switch (await action()) {
      case Ok(:final data):
        emit(Success(data));
      case Err(:final failure):
        emit(Failed(failure.message));
    }
  }

  Future<void> check() => _run(() => _current(const NoParams()));

  Future<void> signIn(String email, String password) =>
      _run(() => _signIn((email: email, password: password)));

  Future<void> register(String email, String password) =>
      _run(() => _register((email: email, password: password)));

  Future<void> signInWithGoogle() => _run(() => _google(const NoParams()));

  Future<void> verifyCode(String id, String code) =>
      _run(() => _verify((id: id, code: code)));

  Future<String?> sendCode(String phone) async {
    emit(const Loading());
    switch (await _sendCode(phone)) {
      case Ok(:final data):
        if (data.isEmpty) {
          await check();
        } else {
          emit(const Initial());
        }
        return data;
      case Err(:final failure):
        emit(Failed(failure.message));
        return null;
    }
  }

  Future<bool> updateProfile(AppUser user) async {
    switch (await _updateProfile(user)) {
      case Ok(:final data):
        emit(Success(data));
        return true;
      case Err():
        return false;
    }
  }

  Future<void> signOut() async {
    await _signOut(const NoParams());
    emit(const Success(null));
  }
}
