// Recipe Repository
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/core/network/api_service.dart';
import 'package:boilielab_mobile/src/core/database/app_database.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

part 'recipe_repository.freezed.dart';

class RecipeRepository {
  final ApiService _api;
  final AppDatabase _db;

  RecipeRepository(this._api, this._db);

  static const _recettesKey = 'local_recettes';
  static const _recetteIngredientsKey = 'local_recipe_ingredients';
  static const _recetteEtapesKey = 'local_recipe_etapes';

  // ==================== REMOTE (API) ====================
  Future<PaginatedResponse<RecetteSummary>> getRecettes({
    int page = 1,
    int perPage = 20,
    String? statut,
    String? search,
    String? categorie,
    String? orderBy,
    String? orderDir,
  }) async {
    return await _api.getRecettes(
      page: page,
      perPage: perPage,
      statut: statut,
      search: search,
      categorie: categorie,
      orderBy: orderBy,
      orderDir: orderDir,
    );
  }

  Future<RecetteDetail> getRecette(int id) async {
    return await _api.getRecette(id);
  }

  Future<RecetteDetail> createRecette(CreateRecetteRequest request) async {
    return await _api.createRecette(request);
  }

  Future<RecetteDetail> updateRecette(int id, UpdateRecetteRequest request) async {
    return await _api.updateRecette(id, request);
  }

  Future<void> deleteRecette(int id) async {
    await _api.deleteRecette(id);
  }

  Future<List<RecetteVersion>> getVersions(int id) async {
    return await _api.getVersions(id);
  }

  Future<RecetteDetail> getVersion(int id, int version) async {
    return await _api.getVersion(id, version);
  }

  // ==================== LOCAL (SharedPreferences) ====================
  Stream<List<RecetteData>> watchRecettes({String? search, String? statut}) async* {
    yield await getRecettesLocal(search: search, statut: statut);
  }

  Future<List<RecetteData>> getRecettesLocal({String? search, String? statut}) async {
    final all = _db.getList(_recettesKey, _recetteDataFromJson);
    var filtered = all;
    if (search != null && search.isNotEmpty) {
      filtered = all.where((r) => r.nom.toLowerCase().contains(search.toLowerCase())).toList();
    }
    if (statut != null && statut.isNotEmpty) {
      filtered = all.where((r) => r.statut == statut).toList();
    }
    filtered.sort((a, b) => b.dateModification.compareTo(a.dateModification));
    return filtered;
  }

  Future<RecetteDetailData?> getRecetteLocal(int id) async {
    final recettes = await getRecettesLocal();
    final recette = recettes.firstWhere((r) => r.id == id, orElse: () => throw StateError('not found'));

    final allIngredients = _db.getList(_recetteIngredientsKey, _ingredientDataFromJson);
    final ingredients = allIngredients.where((i) => i.recetteId == id).toList();
    ingredients.sort((a, b) => a.ordre.compareTo(b.ordre));

    final allEtapes = _db.getList(_recetteEtapesKey, _etapeDataFromJson);
    final etapes = allEtapes.where((e) => e.recetteId == id).toList();
    etapes.sort((a, b) => a.ordre.compareTo(b.ordre));

    return RecetteDetailData(
      recette: recette,
      ingredients: ingredients,
      etapes: etapes,
    );
  }

  Future<int> createRecetteLocal(RecetteDetailData data) async {
    final all = await getRecettesLocal();
    final newId = all.isNotEmpty ? all.map((r) => r.id).reduce((a, b) => a > b ? a : b) + 1 : 1;
    final newRecette = data.recette.copyWith(
      id: newId,
      localId: const Uuid().v4(),
      serverId: null,
      isSynced: false,
    );
    all.add(newRecette);
    await _db.setList(_recettesKey, all, _recetteDataToJson);

    // Ingredients
    final allIngredients = _db.getList(_recetteIngredientsKey, _ingredientDataFromJson);
    for (final ing in data.ingredients) {
      allIngredients.add(ing.copyWith(id: allIngredients.length + 1, recetteId: newId));
    }
    await _db.setList(_recetteIngredientsKey, allIngredients, _ingredientDataToJson);

    // Etapes
    final allEtapes = _db.getList(_recetteEtapesKey, _etapeDataFromJson);
    for (final etape in data.etapes) {
      allEtapes.add(etape.copyWith(id: allEtapes.length + 1, recetteId: newId));
    }
    await _db.setList(_recetteEtapesKey, allEtapes, _etapeDataToJson);

    return newId;
  }

  Future<void> updateRecetteLocal(int id, RecetteDetailData data) async {
    final all = await getRecettesLocal();
    final index = all.indexWhere((r) => r.id == id);
    if (index != -1) {
      all[index] = data.recette.copyWith(
        isSynced: false,
        dateModification: DateTime.now(),
      );
      await _db.setList(_recettesKey, all, _recetteDataToJson);
    }

    // Replace ingredients
    final allIngredients = _db.getList(_recetteIngredientsKey, _ingredientDataFromJson);
    allIngredients.removeWhere((i) => i.recetteId == id);
    for (final ing in data.ingredients) {
      allIngredients.add(ing.copyWith(recetteId: id));
    }
    await _db.setList(_recetteIngredientsKey, allIngredients, _ingredientDataToJson);

    // Replace etapes
    final allEtapes = _db.getList(_recetteEtapesKey, _etapeDataFromJson);
    allEtapes.removeWhere((e) => e.recetteId == id);
    for (final etape in data.etapes) {
      allEtapes.add(etape.copyWith(recetteId: id));
    }
    await _db.setList(_recetteEtapesKey, allEtapes, _etapeDataToJson);
  }

  Future<void> deleteRecetteLocal(int id) async {
    final all = await getRecettesLocal();
    all.removeWhere((r) => r.id == id);
    await _db.setList(_recettesKey, all, _recetteDataToJson);

    final allIngredients = _db.getList(_recetteIngredientsKey, _ingredientDataFromJson);
    allIngredients.removeWhere((i) => i.recetteId == id);
    await _db.setList(_recetteIngredientsKey, allIngredients, _ingredientDataToJson);

    final allEtapes = _db.getList(_recetteEtapesKey, _etapeDataFromJson);
    allEtapes.removeWhere((e) => e.recetteId == id);
    await _db.setList(_recetteEtapesKey, allEtapes, _etapeDataToJson);
  }

  // ==================== MAPPERS ====================
  RecetteData _recetteDataFromJson(Map<String, dynamic> json) => RecetteData(
    id: json['id'] as int,
    nom: json['nom'] as String,
    description: json['description'] as String?,
    categorie: json['categorie'] as String?,
    objectif: json['objectif'] as String?,
    statut: json['statut'] as String,
    typeRecette: json['typeRecette'] as String?,
    diametre: json['diametre'] as int?,
    version: json['version'] as int,
    dateCreation: DateTime.parse(json['dateCreation'] as String),
    dateModification: DateTime.parse(json['dateModification'] as String),
    isSynced: json['isSynced'] as bool,
    localId: json['localId'] as String?,
    serverId: json['serverId'] as int?,
    imageUrl: json['imageUrl'] as String?,
    imagePath: json['imagePath'] as String?,
    notes: json['notes'] as String?,
    quantiteReference: json['quantiteReference'] as int?,
    uniteReference: json['uniteReference'] as String?,
    tempsRepos: json['tempsRepos'] as int?,
    methodeRoulage: json['methodeRoulage'] as String?,
    tempsCuisson: json['tempsCuisson'] as int?,
    methodeSechage: json['methodeSechage'] as String?,
    conservation: json['conservation'] as String?,
    resultats: json['resultats'] as String?,
  );

  Map<String, dynamic> _recetteDataToJson(RecetteData r) => {
    'id': r.id,
    'nom': r.nom,
    'description': r.description,
    'categorie': r.categorie,
    'objectif': r.objectif,
    'statut': r.statut,
    'typeRecette': r.typeRecette,
    'diametre': r.diametre,
    'version': r.version,
    'dateCreation': r.dateCreation.toIso8601String(),
    'dateModification': r.dateModification.toIso8601String(),
    'isSynced': r.isSynced,
    'localId': r.localId,
    'serverId': r.serverId,
    'imageUrl': r.imageUrl,
    'imagePath': r.imagePath,
    'notes': r.notes,
    'quantiteReference': r.quantiteReference,
    'uniteReference': r.uniteReference,
    'tempsRepos': r.tempsRepos,
    'methodeRoulage': r.methodeRoulage,
    'tempsCuisson': r.tempsCuisson,
    'methodeSechage': r.methodeSechage,
    'conservation': r.conservation,
    'resultats': r.resultats,
  };

  IngredientData _ingredientDataFromJson(Map<String, dynamic> json) => IngredientData(
    id: json['id'] as int,
    recetteId: json['recetteId'] as int,
    nom: json['nom'] as String,
    categorie: json['categorie'] as String?,
    quantite: (json['quantite'] as num?)?.toDouble(),
    unite: json['unite'] as String?,
    ordre: json['ordre'] as int,
    notes: json['notes'] as String?,
  );

  Map<String, dynamic> _ingredientDataToJson(IngredientData i) => {
    'id': i.id,
    'recetteId': i.recetteId,
    'nom': i.nom,
    'categorie': i.categorie,
    'quantite': i.quantite,
    'unite': i.unite,
    'ordre': i.ordre,
    'notes': i.notes,
  };

  EtapeData _etapeDataFromJson(Map<String, dynamic> json) => EtapeData(
    id: json['id'] as int,
    recetteId: json['recetteId'] as int,
    ordre: json['ordre'] as int,
    description: json['description'] as String,
    duree: json['duree'] as String?,
    temperature: json['temperature'] as String?,
  );

  Map<String, dynamic> _etapeDataToJson(EtapeData e) => {
    'id': e.id,
    'recetteId': e.recetteId,
    'ordre': e.ordre,
    'description': e.description,
    'duree': e.duree,
    'temperature': e.temperature,
  };
}

@freezed
class RecetteData with _$RecetteData {
  const factory RecetteData({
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
    required bool isSynced,
    String? localId,
    int? serverId,
    String? imageUrl,
    String? imagePath,
    String? notes,
    int? quantiteReference,
    String? uniteReference,
    int? tempsRepos,
    String? methodeRoulage,
    int? tempsCuisson,
    String? methodeSechage,
    String? conservation,
    String? resultats,
  }) = _RecetteData;
}

@freezed
class IngredientData with _$IngredientData {
  const factory IngredientData({
    required int id,
    required int recetteId,
    required String nom,
    String? categorie,
    double? quantite,
    String? unite,
    required int ordre,
    String? notes,
  }) = _IngredientData;
}

@freezed
class EtapeData with _$EtapeData {
  const factory EtapeData({
    required int id,
    required int recetteId,
    required int ordre,
    required String description,
    String? duree,
    String? temperature,
  }) = _EtapeData;
}

@freezed
class RecetteDetailData with _$RecetteDetailData {
  const factory RecetteDetailData({
    required RecetteData recette,
    required List<IngredientData> ingredients,
    required List<EtapeData> etapes,
  }) = _RecetteDetailData;
}
