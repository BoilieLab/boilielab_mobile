// API Service using Dio directly (no Retrofit)
import 'package:dio/dio.dart';
import 'package:boilielab_mobile/src/core/network/api_config.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

class ApiService {
  final Dio dio;
  final String baseUrl;

  ApiService({required this.dio, required this.baseUrl});

  String _url(String path) => '$baseUrl${ApiConfig.apiPrefix}$path';

  // ==================== AUTH ====================
  Future<AuthResponse> register(RegisterRequest request) async {
    final response = await dio.post(_url('/auth/register'), data: request.toJson());
    return _parseAuthResponse(response.data as Map<String, dynamic>);
  }

  Future<AuthResponse> login(LoginRequest request) async {
    final response = await dio.post(_url('/auth/login'), data: request.toJson());
    return _parseAuthResponse(response.data as Map<String, dynamic>);
  }

  Future<User> getMe() async {
    final response = await dio.get(_url('/auth/me'));
    final data = response.data as Map<String, dynamic>;
    // L'endpoint /me peut renvoyer { user: {...} } ou directement {...}
    final userJson = data['user'] ?? data;
    return User.fromJson(userJson as Map<String, dynamic>);
  }

  Future<AuthResponse> refresh(RefreshRequest request) async {
    final response = await dio.post(_url('/auth/refresh'), data: request.toJson());
    return _parseAuthResponse(response.data as Map<String, dynamic>);
  }

  /// Parse une réponse d'authentification au format Flask {token, user}
  /// ou {accessToken, refreshToken, user}.
  AuthResponse _parseAuthResponse(Map<String, dynamic> data) {
    final accessToken = data['accessToken'] ?? data['access_token'] ?? data['token'];
    final refreshToken = data['refreshToken'] ?? data['refresh_token'] ?? data['token'];
    User? user;
    try {
      final userJson = data['user'];
      if (userJson != null) {
        user = User.fromJson(userJson as Map<String, dynamic>);
      }
    } catch (_) {
      // Si le parsing du user échoue, on laisse user à null et l'auth_state
      // créera un user minimal sans faire échouer l'authentification.
      user = null;
    }
    return AuthResponse(
      accessToken: (accessToken as String?) ?? '',
      refreshToken: (refreshToken as String?) ?? '',
      user: user,
    );
  }

  Future<void> logout() async {
    await dio.post(_url('/auth/logout'));
  }

  // Admin endpoints
  Future<PaginatedResponse<User>> getUsers({int page = 1, int perPage = 20}) async {
    final query = <String, dynamic>{'page': page, 'per_page': perPage};
    final response = await dio.get(_url('/auth/users'), queryParameters: query);
    return PaginatedResponse<User>.fromJson(response.data as Map<String, dynamic>, (json) => User.fromJson(json as Map<String, dynamic>));
  }

  Future<User> updateUser(int id, UpdateUserRequest request) async {
    final response = await dio.put(_url('/auth/users/$id'), data: request.toJson());
    return User.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteUser(int id) async {
    await dio.delete(_url('/auth/users/$id'));
  }

  // ==================== RECETTES ====================
  Future<PaginatedResponse<RecetteSummary>> getRecettes({
    int page = 1, int perPage = 20, String? statut, String? search, String? categorie, String? orderBy, String? orderDir,
  }) async {
    final query = <String, dynamic>{'page': page, 'per_page': perPage};
    if (statut != null) query['statut'] = statut;
    if (search != null) query['search'] = search;
    if (categorie != null) query['categorie'] = categorie;
    if (orderBy != null) query['order_by'] = orderBy;
    if (orderDir != null) query['order_dir'] = orderDir;
    final response = await dio.get(_url('/recettes'), queryParameters: query);
    return PaginatedResponse<RecetteSummary>.fromJson(response.data as Map<String, dynamic>, (json) => RecetteSummary.fromJson(json as Map<String, dynamic>));
  }

  Future<RecetteDetail> createRecette(CreateRecetteRequest request) async {
    final response = await dio.post(_url('/recettes'), data: request.toJson());
    return RecetteDetail.fromJson(response.data as Map<String, dynamic>);
  }

  Future<RecetteDetail> getRecette(int id) async {
    final response = await dio.get(_url('/recettes/$id'));
    return RecetteDetail.fromJson(response.data as Map<String, dynamic>);
  }

  Future<RecetteDetail> updateRecette(int id, UpdateRecetteRequest request) async {
    final response = await dio.put(_url('/recettes/$id'), data: request.toJson());
    return RecetteDetail.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteRecette(int id) async {
    await dio.delete(_url('/recettes/$id'));
  }

  // Versions
  Future<List<RecetteVersion>> getVersions(int id) async {
    final response = await dio.get(_url('/recettes/$id/versions'));
    return (response.data as List<dynamic>).map((e) => RecetteVersion.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<RecetteDetail> getVersion(int id, int version) async {
    final response = await dio.get(_url('/recettes/$id/versions/$version'));
    return RecetteDetail.fromJson(response.data as Map<String, dynamic>);
  }

  // ==================== INGRÉDIENTS ====================
  Future<List<Ingredient>> getIngredients({String? categorie}) async {
    final query = <String, dynamic>{};
    if (categorie != null) query['categorie'] = categorie;
    final response = await dio.get(_url('/ingredients'), queryParameters: query);
    return (response.data as List<dynamic>).map((e) => Ingredient.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Ingredient> createIngredient(CreateIngredientRequest request) async {
    final response = await dio.post(_url('/ingredients'), data: request.toJson());
    return Ingredient.fromJson(response.data as Map<String, dynamic>);
  }

  Future<Ingredient> updateIngredient(int id, UpdateIngredientRequest request) async {
    final response = await dio.put(_url('/ingredients/$id'), data: request.toJson());
    return Ingredient.fromJson(response.data as Map<String, dynamic>);
  }

  // ==================== SESSIONS PÊCHE ====================
  Future<PaginatedResponse<SessionPeche>> getSessions({int page = 1, int perPage = 20, int? recetteId}) async {
    final query = <String, dynamic>{'page': page, 'per_page': perPage};
    if (recetteId != null) query['recette_id'] = recetteId;
    final response = await dio.get(_url('/sessions'), queryParameters: query);
    return PaginatedResponse<SessionPeche>.fromJson(response.data as Map<String, dynamic>, (json) => SessionPeche.fromJson(json as Map<String, dynamic>));
  }

  Future<SessionPeche> createSession(CreateSessionRequest request) async {
    final response = await dio.post(_url('/sessions'), data: request.toJson());
    return SessionPeche.fromJson(response.data as Map<String, dynamic>);
  }

  Future<SessionPeche> updateSession(int id, UpdateSessionRequest request) async {
    final response = await dio.put(_url('/sessions/$id'), data: request.toJson());
    return SessionPeche.fromJson(response.data as Map<String, dynamic>);
  }

  // ==================== SYNCHRONISATION ====================
  Future<List<SyncHistory>> getSyncHistory({String? appareil, int limit = 50}) async {
    final query = <String, dynamic>{'limit': limit};
    if (appareil != null) query['appareil'] = appareil;
    final response = await dio.get(_url('/sync/history'), queryParameters: query);
    return (response.data as List<dynamic>).map((e) => SyncHistory.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<SyncQueueItem>> getSyncQueue({String? appareil}) async {
    final query = <String, dynamic>{};
    if (appareil != null) query['appareil'] = appareil;
    final response = await dio.get(_url('/sync/queue'), queryParameters: query);
    return (response.data as List<dynamic>).map((e) => SyncQueueItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<SyncPullResponse> pull(SyncPullRequest request) async {
    final response = await dio.post(_url('/sync/pull'), data: request.toJson());
    final data = Map<String, dynamic>.from(response.data as Map<String, dynamic>);
    // Rendre résilient aux champs listes null renvoyés par Flask
    _ensureList(data, 'recettes');
    _ensureList(data, 'ingredients');
    _ensureList(data, 'sessions');
    _ensureList(data, 'deletedRecettes');
    _ensureList(data, 'deletedIngredients');
    _ensureList(data, 'deletedSessions');
    return SyncPullResponse.fromJson(data);
  }

  /// Remplace un champ null ou absent par une liste vide pour éviter les erreurs de cast freezed.
  void _ensureList(Map<String, dynamic> data, String key) {
    if (data[key] == null) {
      data[key] = <dynamic>[];
    }
  }

  Future<SyncPushResponse> push(SyncPushRequest request) async {
    final response = await dio.post(_url('/sync/push'), data: request.toJson());
    final data = Map<String, dynamic>.from(response.data as Map<String, dynamic>);
    _ensureList(data, 'recettes');
    _ensureList(data, 'ingredients');
    _ensureList(data, 'sessions');
    _ensureList(data, 'conflicts');
    return SyncPushResponse.fromJson(data);
  }

  Future<List<SyncConflict>> getConflicts({String? appareil, bool? resolved}) async {
    final query = <String, dynamic>{};
    if (appareil != null) query['appareil'] = appareil;
    if (resolved != null) query['resolved'] = resolved;
    final response = await dio.get(_url('/sync/conflicts'), queryParameters: query);
    return (response.data as List<dynamic>).map((e) => SyncConflict.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> resolveConflict(int id, ResolveConflictRequest request) async {
    await dio.post(_url('/sync/conflicts/$id/resolve'), data: request.toJson());
  }

  Future<void> dismissConflict(int id) async {
    await dio.delete(_url('/sync/conflicts/$id'));
  }

  Future<SyncStatus> getSyncStatus(String appareil) async {
    final response = await dio.get(_url('/sync/status'), queryParameters: {'appareil': appareil});
    return SyncStatus.fromJson(response.data as Map<String, dynamic>);
  }

  // ==================== CONFIG & ENUMS ====================
  Future<Map<String, dynamic>> getConfig() async {
    final response = await dio.get(_url('/config'));
    return response.data;
  }

  Future<ConfigValue> getConfigValue(String key) async {
    final response = await dio.get(_url('/config/$key'));
    return ConfigValue.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ConfigValue> setConfig(SetConfigRequest request) async {
    final response = await dio.post(_url('/config'), data: request.toJson());
    return ConfigValue.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<Backup>> getBackups({int limit = 20}) async {
    final response = await dio.get(_url('/backups'), queryParameters: {'limit': limit});
    return (response.data as List<dynamic>).map((e) => Backup.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Stats> getStats() async {
    final response = await dio.get(_url('/stats'));
    return Stats.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<String>> getStatuts() async {
    final response = await dio.get(_url('/enums/statuts'));
    return List<String>.from(response.data);
  }

  Future<List<String>> getCategories() async {
    final response = await dio.get(_url('/enums/categories'));
    return List<String>.from(response.data);
  }
}
