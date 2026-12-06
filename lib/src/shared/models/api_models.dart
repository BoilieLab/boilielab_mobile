// Shared API Models with Freezed
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:json_annotation/json_annotation.dart';

part 'api_models.freezed.dart';
part 'api_models.g.dart';

// ==================== BASE ====================
class PaginatedResponse<T> {
  final List<T> items;
  final int total;
  final int page;
  final int perPage;
  final int pages;

  PaginatedResponse({
    required this.items,
    required this.total,
    required this.page,
    required this.perPage,
    required this.pages,
  });

  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object?) fromJsonT,
  ) {
    return PaginatedResponse<T>(
      items: (json['items'] as List<dynamic>).map(fromJsonT).toList(),
      total: json['total'] as int,
      page: json['page'] as int,
      perPage: json['perPage'] as int,
      pages: json['pages'] as int,
    );
  }

  Map<String, dynamic> toJson(Object? Function(T) toJsonT) {
    return {
      'items': items.map((e) => toJsonT(e)).toList(),
      'total': total,
      'page': page,
      'perPage': perPage,
      'pages': pages,
    };
  }
}

// ==================== AUTH ====================
@freezed
class AuthResponse with _$AuthResponse {
  const factory AuthResponse({
    required String accessToken,
    required String refreshToken,
    User? user,
  }) = _AuthResponse;

  factory AuthResponse.fromJson(Map<String, dynamic> json) =>
      _$AuthResponseFromJson(json);
}

@freezed
class RegisterRequest with _$RegisterRequest {
  const factory RegisterRequest({
    required String email,
    @JsonKey(name: 'mot_de_passe') required String motDePasse,
    required String nom,
  }) = _RegisterRequest;

  factory RegisterRequest.fromJson(Map<String, dynamic> json) =>
      _$RegisterRequestFromJson(json);
}

@freezed
class LoginRequest with _$LoginRequest {
  const factory LoginRequest({
    required String email,
    @JsonKey(name: 'mot_de_passe') required String motDePasse,
  }) = _LoginRequest;

  factory LoginRequest.fromJson(Map<String, dynamic> json) =>
      _$LoginRequestFromJson(json);
}

@freezed
class RefreshRequest with _$RefreshRequest {
  const factory RefreshRequest({
    required String refreshToken,
  }) = _RefreshRequest;

  factory RefreshRequest.fromJson(Map<String, dynamic> json) =>
      _$RefreshRequestFromJson(json);
}

@freezed
class UpdateUserRequest with _$UpdateUserRequest {
  const factory UpdateUserRequest({
    String? nom,
    String? email,
    bool? actif,
    String? role,
  }) = _UpdateUserRequest;

  factory UpdateUserRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateUserRequestFromJson(json);
}

// ==================== USER ====================
@freezed
class User with _$User {
  const factory User({
    required int id,
    required String email,
    required String nom,
    required String role,
    required bool actif,
    DateTime? derniereConnexion,
    required DateTime dateCreation,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
}

// ==================== RECETTES ====================
@freezed
class RecetteSummary with _$RecetteSummary {
  const factory RecetteSummary({
    required int id,
    required String nom,
    String? description,
    String? categorie,
    String? objectif,
    required String statut,
    String? typeRecette,
    int? diametre,
    required int version,
    required DateTime dateCreation,
    required DateTime dateModification,
    int? ingredientsCount,
    int? etapesCount,
    String? imageUrl,
    String? imagePath,
  }) = _RecetteSummary;

  factory RecetteSummary.fromJson(Map<String, dynamic> json) =>
      _$RecetteSummaryFromJson(json);
}

@freezed
class RecetteDetail with _$RecetteDetail {
  const factory RecetteDetail({
    required int id,
    required String nom,
    String? description,
    String? categorie,
    String? objectif,
    required String statut,
    String? typeRecette,
    String? notes,
    int? quantiteReference,
    String? uniteReference,
    int? diametre,
    int? tempsRepos,
    String? methodeRoulage,
    int? tempsCuisson,
    String? methodeSechage,
    String? conservation,
    String? resultats,
    required int version,
    required DateTime dateCreation,
    required DateTime dateModification,
    required List<IngredientRecette> ingredients,
    required List<EtapeRecette> etapes,
    String? imageUrl,
    String? imagePath,
  }) = _RecetteDetail;

  factory RecetteDetail.fromJson(Map<String, dynamic> json) =>
      _$RecetteDetailFromJson(json);
}

@freezed
class IngredientRecette with _$IngredientRecette {
  const factory IngredientRecette({
    required int id,
    required int recetteId,
    required String nom,
    String? categorie,
    double? quantite,
    String? unite,
    required int ordre,
    String? notes,
  }) = _IngredientRecette;

  factory IngredientRecette.fromJson(Map<String, dynamic> json) =>
      _$IngredientRecetteFromJson(json);
}

@freezed
class EtapeRecette with _$EtapeRecette {
  const factory EtapeRecette({
    required int id,
    required int recetteId,
    required int ordre,
    required String description,
    String? duree,
    String? temperature,
  }) = _EtapeRecette;

  factory EtapeRecette.fromJson(Map<String, dynamic> json) =>
      _$EtapeRecetteFromJson(json);
}

@freezed
class RecetteVersion with _$RecetteVersion {
  const factory RecetteVersion({
    required int id,
    required int recetteId,
    required int numeroVersion,
    String? commentaire,
    required Map<String, dynamic> donneesRecette,
    required DateTime dateCreation,
  }) = _RecetteVersion;

  factory RecetteVersion.fromJson(Map<String, dynamic> json) =>
      _$RecetteVersionFromJson(json);
}

@freezed
class CreateRecetteRequest with _$CreateRecetteRequest {
  const factory CreateRecetteRequest({
    required String nom,
    String? description,
    String? categorie,
    String? objectif,
    String? statut,
    String? typeRecette,
    String? notes,
    int? quantiteReference,
    String? uniteReference,
    int? diametre,
    int? tempsRepos,
    String? methodeRoulage,
    int? tempsCuisson,
    String? methodeSechage,
    String? conservation,
    String? resultats,
    required List<CreateIngredientRecetteRequest> ingredients,
    required List<CreateEtapeRecetteRequest> etapes,
    String? imageUrl,
    String? imagePath,
  }) = _CreateRecetteRequest;

  factory CreateRecetteRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateRecetteRequestFromJson(json);
}

@freezed
class CreateIngredientRecetteRequest with _$CreateIngredientRecetteRequest {
  const factory CreateIngredientRecetteRequest({
    required String nom,
    String? categorie,
    double? quantite,
    String? unite,
    required int ordre,
    String? notes,
  }) = _CreateIngredientRecetteRequest;

  factory CreateIngredientRecetteRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateIngredientRecetteRequestFromJson(json);
}

@freezed
class CreateEtapeRecetteRequest with _$CreateEtapeRecetteRequest {
  const factory CreateEtapeRecetteRequest({
    required int ordre,
    required String description,
    String? duree,
    String? temperature,
  }) = _CreateEtapeRecetteRequest;

  factory CreateEtapeRecetteRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateEtapeRecetteRequestFromJson(json);
}

@freezed
class UpdateRecetteRequest with _$UpdateRecetteRequest {
  const factory UpdateRecetteRequest({
    String? nom,
    String? description,
    String? categorie,
    String? objectif,
    String? statut,
    String? typeRecette,
    String? notes,
    int? quantiteReference,
    String? uniteReference,
    int? diametre,
    int? tempsRepos,
    String? methodeRoulage,
    int? tempsCuisson,
    String? methodeSechage,
    String? conservation,
    String? resultats,
    List<CreateIngredientRecetteRequest>? ingredients,
    List<CreateEtapeRecetteRequest>? etapes,
    String? imageUrl,
    String? imagePath,
  }) = _UpdateRecetteRequest;

  factory UpdateRecetteRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateRecetteRequestFromJson(json);
}

// ==================== INGRÉDIENTS (Bibliothèque) ====================
@freezed
class Ingredient with _$Ingredient {
  const factory Ingredient({
    required int id,
    required String nom,
    required String categorie,
    required String uniteStock,
    required double quantiteStock,
    required double seuilAlerte,
    required DateTime dateCreation,
    required DateTime dateModification,
  }) = _Ingredient;

  factory Ingredient.fromJson(Map<String, dynamic> json) =>
      _$IngredientFromJson(json);
}

@freezed
class CreateIngredientRequest with _$CreateIngredientRequest {
  const factory CreateIngredientRequest({
    required String nom,
    required String categorie,
    required String uniteStock,
    double? quantiteStock,
    double? seuilAlerte,
  }) = _CreateIngredientRequest;

  factory CreateIngredientRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateIngredientRequestFromJson(json);
}

@freezed
class UpdateIngredientRequest with _$UpdateIngredientRequest {
  const factory UpdateIngredientRequest({
    double? quantiteStock,
    double? seuilAlerte,
  }) = _UpdateIngredientRequest;

  factory UpdateIngredientRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateIngredientRequestFromJson(json);
}

// ==================== SESSIONS PÊCHE ====================
@freezed
class SessionPeche with _$SessionPeche {
  const factory SessionPeche({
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
    String? imageUrl,
    String? imagePath,
  }) = _SessionPeche;

  factory SessionPeche.fromJson(Map<String, dynamic> json) =>
      _$SessionPecheFromJson(json);
}

@freezed
class CreateSessionRequest with _$CreateSessionRequest {
  const factory CreateSessionRequest({
    int? recetteId,
    required DateTime dateSession,
    String? lieu,
    String? conditions,
    String? resultats,
    String? notes,
    String? imageUrl,
    String? imagePath,
  }) = _CreateSessionRequest;

  factory CreateSessionRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateSessionRequestFromJson(json);
}

@freezed
class UpdateSessionRequest with _$UpdateSessionRequest {
  const factory UpdateSessionRequest({
    int? recetteId,
    required DateTime dateSession,
    String? lieu,
    String? conditions,
    String? resultats,
    String? notes,
    String? imageUrl,
    String? imagePath,
  }) = _UpdateSessionRequest;

  factory UpdateSessionRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateSessionRequestFromJson(json);
}

// ==================== SYNCHRONISATION ====================
@freezed
class SyncHistory with _$SyncHistory {
  const factory SyncHistory({
    required int id,
    required String appareil,
    required String type, // 'pull' or 'push'
    required String statut, // 'success', 'partial', 'failed'
    int? recettesSync,
    int? ingredientsSync,
    int? sessionsSync,
    String? erreur,
    required DateTime dateSync,
  }) = _SyncHistory;

  factory SyncHistory.fromJson(Map<String, dynamic> json) =>
      _$SyncHistoryFromJson(json);
}

@freezed
class SyncQueueItem with _$SyncQueueItem {
  const factory SyncQueueItem({
    required int id,
    required String appareil,
    required String operation, // 'create', 'update', 'delete'
    required String entityType, // 'recette', 'ingredient', 'session'
    int? entityId,
    String? localId,
    required Map<String, dynamic> data,
    int? version,
    required int tentatives,
    required DateTime dateCreation,
    DateTime? dateTraitement,
  }) = _SyncQueueItem;

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) =>
      _$SyncQueueItemFromJson(json);
}

@freezed
class SyncPullRequest with _$SyncPullRequest {
  const factory SyncPullRequest({
    required String appareil,
    DateTime? lastSync,
    bool? full,
  }) = _SyncPullRequest;

  factory SyncPullRequest.fromJson(Map<String, dynamic> json) =>
      _$SyncPullRequestFromJson(json);
}

@freezed
class SyncPullResponse with _$SyncPullResponse {
  const factory SyncPullResponse({
    required List<RecetteDetail> recettes,
    required List<Ingredient> ingredients,
    required List<SessionPeche> sessions,
    required List<int> deletedRecettes,
    required List<int> deletedIngredients,
    required List<int> deletedSessions,
    required DateTime serverTime,
  }) = _SyncPullResponse;

  factory SyncPullResponse.fromJson(Map<String, dynamic> json) =>
      _$SyncPullResponseFromJson(json);
}

@freezed
class SyncPushRequest with _$SyncPushRequest {
  const factory SyncPushRequest({
    required String appareil,
    required List<SyncOperation> recettes,
    required List<SyncOperation> ingredients,
    required List<SyncOperation> sessions,
  }) = _SyncPushRequest;

  factory SyncPushRequest.fromJson(Map<String, dynamic> json) =>
      _$SyncPushRequestFromJson(json);
}

@freezed
class SyncOperation with _$SyncOperation {
  const factory SyncOperation({
    String? localId,
    int? id,
    required String action, // 'create', 'update', 'delete'
    Map<String, dynamic>? data,
    int? version,
  }) = _SyncOperation;

  factory SyncOperation.fromJson(Map<String, dynamic> json) =>
      _$SyncOperationFromJson(json);
}

@freezed
class SyncPushResponse with _$SyncPushResponse {
  const factory SyncPushResponse({
    required List<SyncResult> recettes,
    required List<SyncResult> ingredients,
    required List<SyncResult> sessions,
    required List<SyncConflict> conflicts,
  }) = _SyncPushResponse;

  factory SyncPushResponse.fromJson(Map<String, dynamic> json) =>
      _$SyncPushResponseFromJson(json);
}

@freezed
class SyncResult with _$SyncResult {
  const factory SyncResult({
    String? localId,
    required int id,
    required String action,
    int? version,
    String? error,
  }) = _SyncResult;

  factory SyncResult.fromJson(Map<String, dynamic> json) =>
      _$SyncResultFromJson(json);
}

@freezed
class SyncConflict with _$SyncConflict {
  const factory SyncConflict({
    required int id,
    required String appareil,
    required String entityType,
    required int entityId,
    required String conflictType, // 'version', 'deleted', 'modified'
    required Map<String, dynamic> serverData,
    required Map<String, dynamic> clientData,
    required DateTime dateCreation,
    bool? resolved,
    String? resolution, // 'server_wins', 'client_wins', 'merged'
    Map<String, dynamic>? mergedData,
  }) = _SyncConflict;

  factory SyncConflict.fromJson(Map<String, dynamic> json) =>
      _$SyncConflictFromJson(json);
}

@freezed
class ResolveConflictRequest with _$ResolveConflictRequest {
  const factory ResolveConflictRequest({
    required String resolution, // 'server_wins', 'client_wins', 'merged'
    Map<String, dynamic>? mergedData,
  }) = _ResolveConflictRequest;

  factory ResolveConflictRequest.fromJson(Map<String, dynamic> json) =>
      _$ResolveConflictRequestFromJson(json);
}

@freezed
class SyncStatus with _$SyncStatus {
  const factory SyncStatus({
    required String appareil,
    DateTime? lastSync,
    required int pendingOperations,
    required int unresolvedConflicts,
    required bool isOnline,
  }) = _SyncStatus;

  factory SyncStatus.fromJson(Map<String, dynamic> json) =>
      _$SyncStatusFromJson(json);
}

// ==================== CONFIG ====================
@freezed
class ConfigValue with _$ConfigValue {
  const factory ConfigValue({
    required String cle,
    required String valeur,
    String? description,
  }) = _ConfigValue;

  factory ConfigValue.fromJson(Map<String, dynamic> json) =>
      _$ConfigValueFromJson(json);
}

@freezed
class SetConfigRequest with _$SetConfigRequest {
  const factory SetConfigRequest({
    required String cle,
    required String valeur,
    String? description,
  }) = _SetConfigRequest;

  factory SetConfigRequest.fromJson(Map<String, dynamic> json) =>
      _$SetConfigRequestFromJson(json);
}

@freezed
class Backup with _$Backup {
  const factory Backup({
    required int id,
    required String nomFichier,
    required int tailleOctets,
    required DateTime dateCreation,
    String? description,
  }) = _Backup;

  factory Backup.fromJson(Map<String, dynamic> json) => _$BackupFromJson(json);
}

@freezed
class Stats with _$Stats {
  const factory Stats({
    required int totalRecettes,
    required int totalIngredients,
    required int totalSessions,
    required int totalUtilisateurs,
    required Map<String, int> recettesParStatut,
    required Map<String, int> ingredientsParCategorie,
  }) = _Stats;

  factory Stats.fromJson(Map<String, dynamic> json) => _$StatsFromJson(json);
}