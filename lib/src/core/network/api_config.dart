// API Configuration
import 'package:flutter/foundation.dart';

class ApiConfig {
  // Production (Railway) — URL unique pour tous (Web, Android, iOS)
  static const String _prodUrl = 'https://boilielab-backend-production.up.railway.app';

  static String get baseUrl => _prodUrl;

  static const String apiPrefix = '/api';
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);
}