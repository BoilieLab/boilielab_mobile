// Session Repository
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/core/network/api_service.dart';
import 'package:boilielab_mobile/src/core/database/app_database.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

part 'session_repository.freezed.dart';

class SessionRepository {
  final ApiService _api;
  final AppDatabase _db;

  SessionRepository(this._api, this._db);

  static const _sessionsKey = 'local_sessions';

  // ==================== REMOTE (API) ====================
  ApiService get api => _api;

  Future<PaginatedResponse<SessionPeche>> getSessions({
    int page = 1,
    int perPage = 20,
    int? recetteId,
  }) async {
    return await _api.getSessions(page: page, perPage: perPage, recetteId: recetteId);
  }

  Future<SessionPeche> createSession(CreateSessionRequest request) async {
    return await _api.createSession(request);
  }

  Future<SessionPeche> updateSession(int id, UpdateSessionRequest request) async {
    return await _api.updateSession(id, request);
  }

  // ==================== LOCAL (SharedPreferences) ====================
  Stream<List<SessionData>> watchSessions({int? recetteId}) async* {
    yield await getSessionsLocal(recetteId: recetteId);
  }

  Future<List<SessionData>> getSessionsLocal({int? recetteId}) async {
    final all = _db.getList(_sessionsKey, _sessionDataFromJson);
    var filtered = all;
    if (recetteId != null) {
      filtered = all.where((s) => s.recetteId == recetteId).toList();
    }
    filtered.sort((a, b) => b.dateSession.compareTo(a.dateSession));
    return filtered;
  }

  Future<SessionData?> getSessionLocal(int id) async {
    final all = await getSessionsLocal();
    try {
      return all.firstWhere((s) => s.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<int> createSessionLocal(SessionData data) async {
    final all = await getSessionsLocal();
    final newData = data.copyWith(
      localId: const Uuid().v4(),
      serverId: null,
      isSynced: false,
    );
    all.add(newData);
    await _db.setList(_sessionsKey, all, _sessionDataToJson);
    return newData.id;
  }

  Future<void> updateSessionLocal(int id, SessionData data) async {
    final all = await getSessionsLocal();
    final index = all.indexWhere((s) => s.id == id);
    if (index != -1) {
      all[index] = data.copyWith(isSynced: false);
      await _db.setList(_sessionsKey, all, _sessionDataToJson);
    }
  }

  Future<void> deleteSessionLocal(int id) async {
    final all = await getSessionsLocal();
    all.removeWhere((s) => s.id == id);
    await _db.setList(_sessionsKey, all, _sessionDataToJson);
  }

  // ==================== MAPPERS ====================
  SessionData _sessionDataFromJson(Map<String, dynamic> json) => SessionData(
    id: json['id'] as int,
    recetteId: json['recetteId'] as int?,
    recetteNom: json['recetteNom'] as String?,
    dateSession: DateTime.parse(json['dateSession'] as String),
    lieu: json['lieu'] as String?,
    conditions: json['conditions'] as String?,
    resultats: json['resultats'] as String?,
    notes: json['notes'] as String?,
    dateCreation: DateTime.parse(json['dateCreation'] as String),
    dateModification: DateTime.parse(json['dateModification'] as String),
    isSynced: json['isSynced'] as bool,
    localId: json['localId'] as String?,
    serverId: json['serverId'] as int?,
    imageUrl: json['imageUrl'] as String?,
    imagePath: json['imagePath'] as String?,
  );

  Map<String, dynamic> _sessionDataToJson(SessionData s) => {
    'id': s.id,
    'recetteId': s.recetteId,
    'recetteNom': s.recetteNom,
    'dateSession': s.dateSession.toIso8601String(),
    'lieu': s.lieu,
    'conditions': s.conditions,
    'resultats': s.resultats,
    'notes': s.notes,
    'dateCreation': s.dateCreation.toIso8601String(),
    'dateModification': s.dateModification.toIso8601String(),
    'isSynced': s.isSynced,
    'localId': s.localId,
    'serverId': s.serverId,
    'imageUrl': s.imageUrl,
    'imagePath': s.imagePath,
  };
}

@freezed
class SessionData with _$SessionData {
  const factory SessionData({
    required int id,
    int? recetteId,
    String? recetteNom,
    required DateTime dateSession,
    String? lieu,
    String? conditions,
    String? resultats,
    String? notes,
    required DateTime dateCreation,
    required DateTime dateModification,
    required bool isSynced,
    String? localId,
    int? serverId,
    String? imageUrl,
    String? imagePath,
  }) = _SessionData;
}
