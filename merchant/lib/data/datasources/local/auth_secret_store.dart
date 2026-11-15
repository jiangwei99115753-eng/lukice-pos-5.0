import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Token / local credentials. On API 22, [FlutterSecureStorage] 10.x loads
/// `KeyGenParameterSpec` (API 23+) and crashes the process.
abstract class AuthSecretStore {
  Future<String?> read({required String key});
  Future<void> write({required String key, required String value});
  Future<void> delete({required String key});
}

class FlutterAuthSecretStore implements AuthSecretStore {
  FlutterAuthSecretStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read({required String key}) => _storage.read(key: key);

  @override
  Future<void> write({required String key, required String value}) {
    return _storage.write(key: key, value: value);
  }

  @override
  Future<void> delete({required String key}) => _storage.delete(key: key);
}

class PrefsAuthSecretStore implements AuthSecretStore {
  PrefsAuthSecretStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<String?> read({required String key}) async => _prefs.getString(key);

  @override
  Future<void> write({required String key, required String value}) {
    return _prefs.setString(key, value);
  }

  @override
  Future<void> delete({required String key}) async {
    await _prefs.remove(key);
  }
}
