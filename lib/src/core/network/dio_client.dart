// Dio Client with JWT Interceptors
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/core/network/api_config.dart';
import 'package:boilielab_mobile/src/core/storage/secure_storage.dart';

final dioProvider = Provider<Dio>((ref) {
  final secureStorage = ref.watch(secureStorageProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      sendTimeout: ApiConfig.sendTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      validateStatus: (status) => status != null && status < 500,
    ),
  );

  // Request Interceptor - Add JWT token
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await secureStorage.getAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) async {
        // Handle 401 - Token expired, try refresh
        if (error.response?.statusCode == 401) {
          final refreshed = await _tryRefreshToken(ref, secureStorage);
          if (refreshed) {
            // Retry original request with new token
            final token = await secureStorage.getAccessToken();
            error.requestOptions.headers['Authorization'] = 'Bearer $token';
            final response = await dio.fetch(error.requestOptions);
            return handler.resolve(response);
          } else {
            // Refresh failed - clear storage and redirect to login
            await secureStorage.clearAll();
            // Navigation handled by auth state listener
          }
        }
        return handler.next(error);
      },
    ),
  );

  // Logging interceptor (dev only)
  dio.interceptors.add(
    LogInterceptor(
      requestBody: true,
      responseBody: true,
      requestHeader: false,
      responseHeader: false,
      error: true,
    ),
  );

  return dio;
});

Future<bool> _tryRefreshToken(Ref ref, SecureStorage secureStorage) async {
  final refreshToken = await secureStorage.getRefreshToken();
  if (refreshToken == null || refreshToken.isEmpty) return false;

  try {
    final response = await Dio().post(
      '${ApiConfig.baseUrl}${ApiConfig.apiPrefix}/auth/refresh',
      data: {'refresh_token': refreshToken},
    );

    if (response.statusCode == 200) {
      final data = response.data as Map<String, dynamic>;
      await secureStorage.saveTokens(
        accessToken: data['access_token'] as String,
        refreshToken: data['refresh_token'] as String,
      );
      return true;
    }
  } catch (_) {
    // Ignore - will return false
  }
  return false;
}