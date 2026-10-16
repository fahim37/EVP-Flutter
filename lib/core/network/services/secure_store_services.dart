// lib/core/network/services/secure_store_services.dart

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutx_core/flutx_core.dart';

class SecureStoreServices {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Singleton Instance
  static final SecureStoreServices _instance = SecureStoreServices._internal();

  // Private constructor
  SecureStoreServices._internal();

  // Factory constructor to return the singleton instance
  factory SecureStoreServices() => _instance;

  /// [Method to store data securely]
  Future<void> storeData(String key, String value) async {
    DPrint.log("Successfully stored the data");
    await _storage.write(key: key, value: value);
  }

  /// [Method to retrieve data securely]
  Future<String?> retrieveData(String key) async {
    return await _storage.read(key: key);
  }

  /// [Method to delete data securely]
  Future<void> deleteData(String key) async {
    await _storage.delete(key: key);
  }

  /// [Medele all the data securely]
  Future<void> deleteAllData({bool preserveRememberedEmail = false}) async {
    if (!preserveRememberedEmail) {
      await _storage.deleteAll();
      return;
    }
    final values = await _storage.readAll();
    await Future.wait([
      for (final key in values.keys.toList())
        if (key != 'email' && key != 'rememberMe') _storage.delete(key: key),
    ]);
  }

  /// Remember only the email, never a password, across sign-outs and restarts.
  Future<String?> loadRememberedEmail() async {
    await deleteData('password');
    final values = await Future.wait([
      retrieveData('email'),
      retrieveData('rememberMe'),
    ]);
    return values[1] == 'true' ? values[0] : null;
  }

  /// Call only after a successful login so failures keep the saved preference.
  Future<void> saveRememberedEmail(
    String email, {
    required bool rememberMe,
  }) async {
    if (!rememberMe) {
      await clearRememberedEmail();
      return;
    }
    await deleteData('password');
    await storeData('email', email.trim().toLowerCase());
    await storeData('rememberMe', 'true');
  }

  Future<void> clearRememberedEmail() async {
    await Future.wait([
      deleteData('email'),
      deleteData('rememberMe'),
      deleteData('password'),
    ]);
  }
}
