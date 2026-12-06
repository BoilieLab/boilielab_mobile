// Local Database placeholder for Web (Drift not available on web)
// Drift will be used on Android where dart:ffi is available
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

SharedPreferences? _sharedPrefs;

/// Call this before runApp to initialize SharedPreferences (required on web).
Future<void> initSharedPreferences() async {
  _sharedPrefs = await SharedPreferences.getInstance();
}

// Simple key-value storage for web
class AppDatabase {
  final SharedPreferences _prefs;

  AppDatabase(this._prefs);

  String? getString(String key) => _prefs.getString(key);

  Future<bool> setString(String key, String value) => _prefs.setString(key, value);

  Future<bool> remove(String key) => _prefs.remove(key);

  bool containsKey(String key) => _prefs.containsKey(key);

  // Store a list of objects as JSON under a key
  Future<bool> setList<T>(String key, List<T> items, Map<String, dynamic> Function(T) toJson) async {
    final jsonList = items.map((e) => toJson(e)).toList();
    return await _prefs.setString(key, jsonEncode(jsonList));
  }

  // Retrieve a list of objects from JSON stored under a key
  List<T> getList<T>(String key, T Function(Map<String, dynamic>) fromJson) {
    final jsonStr = _prefs.getString(key);
    if (jsonStr == null) return [];
    try {
      final List<dynamic> jsonList = jsonDecode(jsonStr);
      return jsonList.map((e) => fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  if (_sharedPrefs == null) {
    throw StateError(
      'SharedPreferences not initialized. Call initSharedPreferences() before runApp().',
    );
  }
  return AppDatabase(_sharedPrefs!);
});
