import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/app_strings.dart';
import '../../../core/base/result.dart';
import '../../../core/services/secure_storage_service.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';
import 'auth_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this.source, this.storage,
      {this.onLoaded, this.onSigningOut});

  final AuthDataSource source;
  final SecureStorageService storage;
  final Future<void> Function()? onLoaded;
  final Future<void> Function()? onSigningOut;

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on FirebaseAuthException catch (e) {
      return Err(Failure(e.message ?? AppStrings.error));
    } catch (_) {
      return const Err(Failure(AppStrings.error));
    }
  }

  Future<AppUser?> _load() async {
    final user = (await source.currentUser())?.toEntity();
    if (user != null) {
      await storage.saveUser(user.id, user.role.name);
      await onLoaded?.call();
    }
    return user;
  }

  Future<Result<AppUser?>> _enter(Future<void> Function() action) =>
      _guard(() async {
        await action();
        return _load();
      });

  @override
  Future<Result<AppUser?>> currentUser() => _guard(_load);

  @override
  Future<Result<AppUser?>> signIn(String email, String password) =>
      _enter(() => source.signIn(email, password));

  @override
  Future<Result<AppUser?>> register(String email, String password) =>
      _enter(() => source.register(email, password));

  @override
  Future<Result<AppUser?>> signInWithGoogle() =>
      _enter(source.signInWithGoogle);

  @override
  Future<Result<String>> sendCode(String phone) =>
      _guard(() => source.sendCode(phone));

  @override
  Future<Result<AppUser?>> verifyCode(String verificationId, String code) =>
      _enter(() => source.verifyCode(verificationId, code));

  @override
  Future<Result<AppUser>> updateProfile(AppUser user) => _guard(() async {
        await source.db.collection('users').doc(user.id).set({
          'name': user.name,
          'phone': user.phone,
          'notifySettings': {
            'status': user.notifyStatus,
            'chat': user.notifyChat,
            'service': user.notifyService,
          },
        }, SetOptions(merge: true));
        return user;
      });

  @override
  Future<Result<void>> signOut() => _guard(() async {
        await onSigningOut?.call();
        await source.signOut();
        await storage.clear();
      });
}
