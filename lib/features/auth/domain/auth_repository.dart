import '../../../core/base/result.dart';
import 'app_user.dart';

abstract class AuthRepository {
  Future<Result<AppUser?>> currentUser();
  Future<Result<AppUser?>> signIn(String email, String password);
  Future<Result<AppUser?>> register(String email, String password);
  Future<Result<AppUser?>> signInWithGoogle();
  Future<Result<String>> sendCode(String phone);
  Future<Result<AppUser?>> verifyCode(String verificationId, String code);
  Future<Result<AppUser>> updateProfile(AppUser user);
  Future<Result<void>> signOut();
}
