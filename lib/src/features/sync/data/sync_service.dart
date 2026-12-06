// Sync Service - Offline-First Synchronization
// Web-compatible: uses SharedPreferences via AppDatabase instead of Drift
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/core/database/app_database.dart';
import 'package:boilielab_mobile/src/core/network/api_service.dart';
import 'package:boilielab_mobile/src/core/storage/secure_storage.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class SyncService {
  final AppDatabase _db;
  final ApiService _api;
  final SecureStorage _storage;

  SyncService(this._db, this._api, this._storage);

  // ==================== PULL (Server → Local) ====================
  Future<SyncPullResponse> pull({bool full = false}) async {
    final deviceId = await _storage.getOrCreateDeviceId();
    DateTime? lastSync;

    if (!full) {
      final lastSyncStr = _db.getString('last_sync');
      if (lastSyncStr != null) {
        lastSync = DateTime.tryParse(lastSyncStr);
      }
    }

    final request = SyncPullRequest(
      appareil: deviceId,
      lastSync: lastSync,
      full: full,
    );

    try {
      final response = await _api.pull(request);

      // Save to local storage (web-compatible)
      await _applyPullResponse(response);

      // Update last sync time
      await _updateLastSync();

      return response;
    } on Exception catch (e) {
      throw Exception('Échec de la synchronisation depuis le serveur : ${_formatError(e)}');
    }
  }

  /// Formate un message d'erreur convivial à partir d'une exception.
  String _formatError(Object e) {
    final msg = e.toString();
    if (msg.contains('401')) {
      return 'Token d\'authentification invalide ou expiré. Veuillez vous reconnecter.';
    }
    if (msg.contains('404')) {
      return 'Endpoint de synchronisation introuvable côté serveur.';
    }
    if (msg.contains('500')) {
      return 'Erreur serveur lors de la synchronisation.';
    }
    return msg;
  }

  Future<void> _applyPullResponse(SyncPullResponse response) async {
    // On web, we cache the data as JSON strings in SharedPreferences
    // Recettes
    for (final recette in response.recettes) {
      await _db.setString('recette_${recette.id}', jsonEncode(recette.toJson()));
    }

    // Ingredients bibliotheque
    for (final ingredient in response.ingredients) {
      await _db.setString('ingredient_${ingredient.id}', jsonEncode(ingredient.toJson()));
    }

    // Sessions
    for (final session in response.sessions) {
      await _db.setString('session_${session.id}', jsonEncode(session.toJson()));
    }

    // Handle deletions
    for (final id in response.deletedRecettes) {
      await _db.remove('recette_$id');
    }
    for (final id in response.deletedIngredients) {
      await _db.remove('ingredient_$id');
    }
    for (final id in response.deletedSessions) {
      await _db.remove('session_$id');
    }
  }

  Future<void> _updateLastSync() async {
    await _db.setString('last_sync', DateTime.now().toIso8601String());
  }

  // ==================== PUSH (Local → Server) ====================
  Future<SyncPushResponse> push() async {
    final deviceId = await _storage.getOrCreateDeviceId();

    // On web, there's no local queue stored in Drift.
    // We send an empty push and rely on the API.
    final request = SyncPushRequest(
      appareil: deviceId,
      recettes: [],
      ingredients: [],
      sessions: [],
    );

    try {
      final response = await _api.push(request);
      return response;
    } on Exception catch (e) {
      throw Exception('Échec de l\'envoi vers le serveur : ${_formatError(e)}');
    }
  }

  // ==================== SYNC STATUS ====================
  Future<SyncStatus> getSyncStatus(String appareil) async {
    final lastSyncStr = _db.getString('last_sync');
    final lastSync = lastSyncStr != null ? DateTime.tryParse(lastSyncStr) : null;
    return SyncStatus(
      appareil: appareil,
      lastSync: lastSync,
      pendingOperations: 0,
      unresolvedConflicts: 0,
      isOnline: true,
    );
  }

  // ==================== CONFLICT RESOLUTION ====================
  Future<List<SyncConflict>> getConflicts({bool? resolved}) async {
    // No local conflict storage on web
    return [];
  }

  Future<void> resolveConflict(int conflictId, String resolution, {Map<String, dynamic>? mergedData}) async {
    await _api.resolveConflict(conflictId, ResolveConflictRequest(
      resolution: resolution,
      mergedData: mergedData,
    ));
  }

  Future<void> dismissConflict(int conflictId) async {
    await _api.dismissConflict(conflictId);
  }

  // ==================== AUTO SYNC ====================
  Future<void> autoSync() async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity == ConnectivityResult.none) return;

    try {
      await pull();
      await push();
    } catch (e) {
      print('Auto sync failed: $e');
    }
  }
}
