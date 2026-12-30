import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final _storage = const FlutterSecureStorage();

  Future<void> saveUser(String id, String role) async {
    await _storage.write(key: 'uid', value: id);
    await _storage.write(key: 'role', value: role);
  }

  Future<void> clear() => _storage.deleteAll();
}
