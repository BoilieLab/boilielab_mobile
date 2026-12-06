// Auth Repository
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/core/network/api_service.dart';
import 'package:boilielab_mobile/src/core/storage/secure_storage.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final api = ref.watch(apiServiceProvider);
  final storage = ref.watch(secureStorageProvider);
  return AuthRepository(api, storage);
});

class AuthRepository {
  final ApiService _api;
  final SecureStorage _storage;

  AuthRepository(this._api, this._storage);

  Future<AuthResponse> register({
    required String email,
    required String password,
    required String nom,
  }) async {
    final request = RegisterRequest(email: email, motDePasse: password, nom: nom);
    final response = await _api.register(request);
    await _storage.saveTokens(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
    );
    return response;
  }

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final request = LoginRequest(email: email, motDePasse: password);
    final response = await _api.login(request);
    await _storage.saveTokens(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
    );
    return response;
  }

  Future<User> getMe() async {
    return await _api.getMe();
  }

  Future<AuthResponse> refresh() async {
    final refreshToken = await _storage.getRefreshToken();
    if (refreshToken == null) throw Exception('No refresh token');
    final request = RefreshRequest(refreshToken: refreshToken);
    final response = await _api.refresh(request);
    await _storage.saveTokens(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
    );
    return response;
  }

  Future<void> logout() async {
    try {
      await _api.logout();
    } finally {
      await _storage.clearAll();
    }
  }

  Future<bool> isLoggedIn() async {
    return await _storage.hasValidTokens();
  }
}