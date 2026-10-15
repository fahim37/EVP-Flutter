// lib/core/network/services/auth_storage_service.dart

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'package:flutx_core/flutx_core.dart';
import 'package:get/get.dart';

import '../constants/key_constants.dart';

class AuthStorageService {
  final FlutterSecureStorage _secureStorage;

  AuthStorageService({FlutterSecureStorage? storage})
    : _secureStorage = storage ?? const FlutterSecureStorage();

  bool _isAuthenticated = false;
  bool get isAuthenticated => _isAuthenticated;

  // Notify consumers only after the stored session has been updated.
  final sessionRevision = 0.obs;

  // Store all auth data (tokens + user ID + role)
  Future<void> storeAuthData({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String userRole, // Added user role parameter
  }) async {
    // Store tokens, user ID, and role in parallel for better performance
    await Future.wait([
      _secureStorage.write(key: KeyConstants.accessToken, value: accessToken),
      _secureStorage.write(key: KeyConstants.refreshToken, value: refreshToken),
      _secureStorage.write(key: KeyConstants.userId, value: userId),
      _secureStorage.write(key: KeyConstants.role, value: userRole),
    ]);
    _isAuthenticated = accessToken.isNotEmpty;
    sessionRevision.value++;
  }

  // Store just access token
  Future<void> storeAccessToken(String token) async {
    await _secureStorage.write(key: KeyConstants.accessToken, value: token);
  }

  // Store just refresh token
  Future<void> storeRefreshToken(String token) async {
    await _secureStorage.write(key: KeyConstants.refreshToken, value: token);
  }

  // Store just user ID
  Future<void> storeUserId(String userId) async {
    await _secureStorage.write(key: KeyConstants.userId, value: userId);
  }

  // Store just user role
  Future<void> storeUserRole(String userRole) async {
    await _secureStorage.write(key: KeyConstants.role, value: userRole);
    sessionRevision.value++;
  }

  // Get access token
  Future<String?> getAccessToken() async {
    final refresh = await getRefreshToken();
    if (refresh != null) {
      try {
        final claims = jsonDecode(
          utf8.decode(
            base64Url.decode(base64Url.normalize(refresh.split('.')[1])),
          ),
        );
        final expiry = (claims['sessionExpiresAt'] ?? claims['exp']) as num?;
        if (expiry != null &&
            DateTime.now().millisecondsSinceEpoch >= expiry * 1000) {
          // Retain the owner until reauthentication so an in-progress screen
          // can only be resumed by the same account.
          _isAuthenticated = false;
          return null;
        }
      } catch (_) {
        /* The server validates legacy or malformed tokens. */
      }
    }
    final accessToken = await _secureStorage.read(
      key: KeyConstants.accessToken,
    );
    if (accessToken != null) {
      _isAuthenticated = true;
    } else {
      _isAuthenticated = false;
    }
    DPrint.info("Access token available: $_isAuthenticated");

    return accessToken;
  }

  // Get refresh token
  Future<String?> getRefreshToken() async {
    return await _secureStorage.read(key: KeyConstants.refreshToken);
  }

  // Get user ID
  Future<String?> getUserId() async {
    return await _secureStorage.read(key: KeyConstants.userId);
  }

  // Get user role
  Future<String?> getUserRole() async {
    return await _secureStorage.read(key: KeyConstants.role);
  }

  // Get all auth data at once
  Future<Map<String, String?>> getAllAuthData() async {
    return {
      'accessToken': await getAccessToken(),
      'refreshToken': await getRefreshToken(),
      'userId': await getUserId(),
    };
  }

  // Store user data as JSON string
  Future<void> storeUserData(String userDataJson) async {
    await _secureStorage.write(key: KeyConstants.userData, value: userDataJson);
  }

  // Get user data JSON string
  Future<String?> getUserData() async {
    return await _secureStorage.read(key: KeyConstants.userData);
  }

  // Clear all auth data (logout)
  Future<void> clearAuthData() async {
    await Future.wait([
      _secureStorage.delete(key: KeyConstants.accessToken),
      _secureStorage.delete(key: KeyConstants.refreshToken),
      _secureStorage.delete(key: KeyConstants.userId),
      _secureStorage.delete(key: KeyConstants.role),
      _secureStorage.delete(key: KeyConstants.userData),
    ]);
    _isAuthenticated = false;
    sessionRevision.value++;
  }

  // Check if user ID exists
  Future<bool> hasUserId() async {
    final userId = await getUserId();
    return userId != null && userId.isNotEmpty;
  }
}
