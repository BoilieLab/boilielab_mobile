// Secure Storage for JWT Tokens
// Uses shared_preferences (web-compatible via localStorage) instead of flutter_secure_storage
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final secureStorageProvider = Provider<SecureStorage>((ref) {
  return SecureStorage();
});

class SecureStorage {
  static SharedPreferences? _prefs;

  static Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // Keys
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _userKey = 'user_data';
  static const _deviceIdKey = 'device_id';

  // Tokens
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    final prefs = await _instance;
    await prefs.setString(_accessTokenKey, accessToken);
    await prefs.setString(_refreshTokenKey, refreshToken);
  }

  Future<String?> getAccessToken() async {
    final prefs = await _instance;
    return prefs.getString(_accessTokenKey);
  }

  Future<String?> getRefreshToken() async {
    final prefs = await _instance;
    return prefs.getString(_refreshTokenKey);
  }

  Future<bool> hasValidTokens() async {
    final access = await getAccessToken();
    final refresh = await getRefreshToken();
    return access != null && access.isNotEmpty && refresh != null && refresh.isNotEmpty;
  }

  Future<void> clearTokens() async {
    final prefs = await _instance;
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
  }

  // User Data
  Future<void> saveUser(Map<String, dynamic> user) async {
    final prefs = await _instance;
    await prefs.setString(_userKey, user.toString());
  }

  Future<Map<String, dynamic>?> getUser() async {
    final prefs = await _instance;
    final data = prefs.getString(_userKey);
    if (data == null) return null;
    return {};
  }

  Future<void> clearUser() async {
    final prefs = await _instance;
    await prefs.remove(_userKey);
  }

  // Device ID for Sync
  Future<String> getOrCreateDeviceId() async {
    final prefs = await _instance;
    var deviceId = prefs.getString(_deviceIdKey);
    if (deviceId == null) {
      deviceId = 'mobile-${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString(_deviceIdKey, deviceId);
    }
    return deviceId;
  }

  // Clear All
  Future<void> clearAll() async {
    final prefs = await _instance;
    await prefs.clear();
  }
}
