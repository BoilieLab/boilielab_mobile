// Ingredient Repository
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/core/network/api_service.dart';
import 'package:boilielab_mobile/src/core/database/app_database.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

part 'ingredient_repository.freezed.dart';

class IngredientRepository {
  final ApiService _api;
  final AppDatabase _db;

  IngredientRepository(this._api, this._db);

  static const _ingredientsKey = 'local_ingredients';

  // ==================== REMOTE (API) ====================
  Future<List<Ingredient>> getIngredients({String? categorie}) async {
    return await _api.getIngredients(categorie: categorie);
  }

  Future<Ingredient> createIngredient(CreateIngredientRequest request) async {
    return await _api.createIngredient(request);
  }

  Future<Ingredient> updateIngredient(int id, UpdateIngredientRequest request) async {
    return await _api.updateIngredient(id, request);
  }

  // ==================== LOCAL (SharedPreferences) ====================
  Stream<List<IngredientData>> watchIngredients({String? categorie}) async* {
    yield await getIngredientsLocal(categorie: categorie);
  }

  Future<List<IngredientData>> getIngredientsLocal({String? categorie}) async {
    final all = _db.getList(_ingredientsKey, _ingredientDataFromJson);
    var filtered = all;
    if (categorie != null && categorie.isNotEmpty) {
      filtered = all.where((i) => i.categorie == categorie).toList();
    }
    filtered.sort((a, b) => a.categorie.compareTo(b.categorie));
    filtered.sort((a, b) => a.nom.compareTo(b.nom));
    return filtered;
  }

  Future<IngredientData?> getIngredientLocal(int id) async {
    final all = await getIngredientsLocal();
    try {
      return all.firstWhere((i) => i.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<int> createIngredientLocal(IngredientData data) async {
    final all = await getIngredientsLocal();
    final newData = data.copyWith(
      serverId: null,
      isSynced: false,
    );
    all.add(newData);
    await _db.setList(_ingredientsKey, all, _ingredientDataToJson);
    return newData.id;
  }

  Future<void> updateIngredientLocal(int id, IngredientData data) async {
    final all = await getIngredientsLocal();
    final index = all.indexWhere((i) => i.id == id);
    if (index != -1) {
      all[index] = data.copyWith(isSynced: false);
      await _db.setList(_ingredientsKey, all, _ingredientDataToJson);
    }
  }

  Future<void> deleteIngredientLocal(int id) async {
    final all = await getIngredientsLocal();
    all.removeWhere((i) => i.id == id);
    await _db.setList(_ingredientsKey, all, _ingredientDataToJson);
  }

  Future<List<String>> getCategoriesLocal() async {
    final all = await getIngredientsLocal();
    final categories = all.map((i) => i.categorie).toSet().toList();
    categories.sort();
    return categories;
  }

  // ==================== MAPPERS ====================
  IngredientData _ingredientDataFromJson(Map<String, dynamic> json) => IngredientData(
    id: json['id'] as int,
    nom: json['nom'] as String,
    categorie: json['categorie'] as String,
    uniteStock: json['uniteStock'] as String,
    quantiteStock: (json['quantiteStock'] as num).toDouble(),
    seuilAlerte: (json['seuilAlerte'] as num).toDouble(),
    dateCreation: DateTime.parse(json['dateCreation'] as String),
    dateModification: DateTime.parse(json['dateModification'] as String),
    isSynced: json['isSynced'] as bool,
    serverId: json['serverId'] as int?,
  );

  Map<String, dynamic> _ingredientDataToJson(IngredientData i) => {
    'id': i.id,
    'nom': i.nom,
    'categorie': i.categorie,
    'uniteStock': i.uniteStock,
    'quantiteStock': i.quantiteStock,
    'seuilAlerte': i.seuilAlerte,
    'dateCreation': i.dateCreation.toIso8601String(),
    'dateModification': i.dateModification.toIso8601String(),
    'isSynced': i.isSynced,
    'serverId': i.serverId,
  };
}

@freezed
class IngredientData with _$IngredientData {
  const factory IngredientData({
    required int id,
    required String nom,
    required String categorie,
    required String uniteStock,
    required double quantiteStock,
    required double seuilAlerte,
    required DateTime dateCreation,
    required DateTime dateModification,
    required bool isSynced,
    int? serverId,
  }) = _IngredientData;
}

// Computed properties (extensions to avoid freezed getter restrictions)
extension IngredientDataExtension on IngredientData {
  bool get isLowStock => quantiteStock <= seuilAlerte && seuilAlerte > 0;
  bool get isOutOfStock => quantiteStock <= 0;
  String get stockStatus {
    if (isOutOfStock) return 'rupture';
    if (isLowStock) return 'alerte';
    return 'ok';
  }
}
