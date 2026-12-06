// Recipe State Management with Riverpod
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:boilielab_mobile/src/features/recipes/data/recipe_repository.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

// ==================== PROVIDERS ====================
final recipeListProvider = StateNotifierProvider<RecipeListNotifier, RecipeListState>((ref) {
  final repository = ref.watch(recipeRepositoryProvider);
  return RecipeListNotifier(repository);
});

final recipeDetailProvider = StateNotifierProvider.family<RecipeDetailNotifier, RecipeDetailState, int>((ref, id) {
  final repository = ref.watch(recipeRepositoryProvider);
  return RecipeDetailNotifier(repository, id);
});

final recipeFormProvider = StateNotifierProvider<RecipeFormNotifier, RecipeFormState>((ref) {
  final repository = ref.watch(recipeRepositoryProvider);
  return RecipeFormNotifier(repository);
});

// ==================== LIST STATE ====================
@immutable
sealed class RecipeListState {
  const RecipeListState();
}

class RecipeListInitial extends RecipeListState {
  const RecipeListInitial();
}

class RecipeListLoading extends RecipeListState {
  const RecipeListLoading();
}

class RecipeListLoaded extends RecipeListState {
  final List<RecetteData> recipes;
  final int page;
  final int totalPages;
  final bool hasMore;
  final bool isLoadingMore;
  final String? search;
  final String? statutFilter;

  const RecipeListLoaded({
    required this.recipes,
    required this.page,
    required this.totalPages,
    required this.hasMore,
    this.isLoadingMore = false,
    this.search,
    this.statutFilter,
  });

  RecipeListLoaded copyWith({
    List<RecetteData>? recipes,
    int? page,
    int? totalPages,
    bool? hasMore,
    bool? isLoadingMore,
    String? search,
    String? statutFilter,
  }) {
    return RecipeListLoaded(
      recipes: recipes ?? this.recipes,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      search: search ?? this.search,
      statutFilter: statutFilter ?? this.statutFilter,
    );
  }
}

class RecipeListError extends RecipeListState {
  final String message;
  const RecipeListError(this.message);
}

class RecipeListNotifier extends StateNotifier<RecipeListState> {
  final RecipeRepository _repository;
  static const _perPage = 20;

  RecipeListNotifier(this._repository) : super(const RecipeListInitial()) {
    loadLocal();
  }

  Future<void> loadLocal({String? search, String? statut}) async {
    state = const RecipeListLoading();
    try {
      final recipes = await _repository.getRecettesLocal(search: search, statut: statut);
      state = RecipeListLoaded(
        recipes: recipes,
        page: 1,
        totalPages: 1,
        hasMore: false,
        search: search,
        statutFilter: statut,
      );
    } catch (e) {
      state = RecipeListError(e.toString());
    }
  }

  Future<void> loadRemote({
    int page = 1,
    String? search,
    String? statut,
    bool refresh = false,
  }) async {
    if (refresh) {
      state = const RecipeListLoading();
    } else if (state is RecipeListLoaded) {
      state = (state as RecipeListLoaded).copyWith(isLoadingMore: true);
    }

    try {
      final response = await _repository.getRecettes(
        page: page,
        perPage: _perPage,
        search: search,
        statut: statut,
      );

      final recipes = response.items.map((r) => _toRecetteData(r)).toList();
      final currentRecipes = refresh || page == 1 ? [] : (state as RecipeListLoaded).recipes;

      state = RecipeListLoaded(
        recipes: [...currentRecipes, ...recipes],
        page: response.page,
        totalPages: response.pages,
        hasMore: response.page < response.pages,
        search: search,
        statutFilter: statut,
      );
    } catch (e) {
      if (state is RecipeListLoaded) {
        state = (state as RecipeListLoaded).copyWith(isLoadingMore: false);
      } else {
        state = RecipeListError(e.toString());
      }
    }
  }

  Future<void> refresh({String? search, String? statut}) async {
    await loadRemote(page: 1, search: search, statut: statut, refresh: true);
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is RecipeListLoaded && current.hasMore && !current.isLoadingMore) {
      await loadRemote(page: current.page + 1, search: current.search, statut: current.statutFilter);
    }
  }

  Future<void> deleteRecipe(int id) async {
    try {
      await _repository.deleteRecette(id);
      if (state is RecipeListLoaded) {
        final current = state as RecipeListLoaded;
        state = current.copyWith(
          recipes: current.recipes.where((r) => r.id != id).toList(),
        );
      }
    } catch (e) {
      // Handle error
    }
  }

  RecetteData _toRecetteData(RecetteSummary r) => RecetteData(
    id: r.id,
    nom: r.nom,
    description: r.description,
    categorie: r.categorie,
    objectif: r.objectif,
    statut: r.statut,
    typeRecette: r.typeRecette,
    diametre: r.diametre,
    version: r.version,
    dateCreation: r.dateCreation,
    dateModification: r.dateModification,
    isSynced: true,
  );
}

// ==================== DETAIL STATE ====================
@immutable
sealed class RecipeDetailState {
  const RecipeDetailState();
}

class RecipeDetailLoading extends RecipeDetailState {
  const RecipeDetailLoading();
}

class RecipeDetailLoaded extends RecipeDetailState {
  final RecetteDetailData data;
  const RecipeDetailLoaded(this.data);
}

class RecipeDetailError extends RecipeDetailState {
  final String message;
  const RecipeDetailError(this.message);
}

class RecipeDetailNotifier extends StateNotifier<RecipeDetailState> {
  final RecipeRepository _repository;
  final int _recipeId;

  RecipeDetailNotifier(this._repository, int recipeId)
      : _recipeId = recipeId, super(const RecipeDetailLoading()) {
    load();
  }

  Future<void> load() async {
    state = const RecipeDetailLoading();
    try {
      final data = await _repository.getRecetteLocal(_recipeId);
      if (data != null) {
        state = RecipeDetailLoaded(data);
      } else {
        // Try remote
        final remote = await _repository.getRecette(_recipeId);
        state = RecipeDetailLoaded(_toDetailData(remote));
      }
    } catch (e) {
      state = RecipeDetailError(e.toString());
    }
  }

  Future<void> refresh() async {
    try {
      final remote = await _repository.getRecette(_recipeId);
      state = RecipeDetailLoaded(_toDetailData(remote));
    } catch (e) {
      // Keep local data if remote fails
    }
  }

  Future<List<RecetteVersion>> loadVersions() async {
    return await _repository.getVersions(_recipeId);
  }

  RecetteDetailData _toDetailData(RecetteDetail r) => RecetteDetailData(
    recette: RecetteData(
      id: r.id,
      nom: r.nom,
      description: r.description,
      categorie: r.categorie,
      objectif: r.objectif,
      statut: r.statut,
      typeRecette: r.typeRecette,
      diametre: r.diametre,
      version: r.version,
      dateCreation: r.dateCreation,
      dateModification: r.dateModification,
      isSynced: true,
    ),
    ingredients: r.ingredients.map((i) => IngredientData(
      id: i.id,
      recetteId: r.id,
      nom: i.nom,
      categorie: i.categorie,
      quantite: i.quantite,
      unite: i.unite,
      ordre: i.ordre,
      notes: i.notes,
    )).toList(),
    etapes: r.etapes.map((e) => EtapeData(
      id: e.id,
      recetteId: r.id,
      ordre: e.ordre,
      description: e.description,
      duree: e.duree,
      temperature: e.temperature,
    )).toList(),
  );
}

// ==================== FORM STATE ====================
@immutable
sealed class RecipeFormState {
  const RecipeFormState();
}

class RecipeFormInitial extends RecipeFormState {
  const RecipeFormInitial();
}

class RecipeFormLoading extends RecipeFormState {
  const RecipeFormLoading();
}

class RecipeFormReady extends RecipeFormState {
  final RecetteDetailData data;
  final bool isEditing;
  final int? editingId;

  const RecipeFormReady({
    required this.data,
    this.isEditing = false,
    this.editingId,
  });

  RecipeFormReady copyWith({
    RecetteDetailData? data,
    bool? isEditing,
    int? editingId,
  }) {
    return RecipeFormReady(
      data: data ?? this.data,
      isEditing: isEditing ?? this.isEditing,
      editingId: editingId ?? this.editingId,
    );
  }
}

class RecipeFormError extends RecipeFormState {
  final String message;
  const RecipeFormError(this.message);
}

class RecipeFormNotifier extends StateNotifier<RecipeFormState> {
  final RecipeRepository _repository;

  RecipeFormNotifier(this._repository) : super(const RecipeFormInitial());

  void initNew() {
    state = RecipeFormReady(
      data: _emptyRecipe(),
      isEditing: false,
    );
  }

  void initEdit(RecetteDetailData data) {
    state = RecipeFormReady(
      data: data,
      isEditing: true,
      editingId: data.recette.id,
    );
  }

  void updateRecetteBase({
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
    List<String>? imagePaths,
    List<String>? imageUrls,
  }) {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      final recette = current.data.recette;
      state = current.copyWith(
        data: current.data.copyWith(
          recette: recette.copyWith(
            nom: nom ?? recette.nom,
            description: description ?? recette.description,
            categorie: categorie ?? recette.categorie,
            objectif: objectif ?? recette.objectif,
            statut: statut ?? recette.statut,
            typeRecette: typeRecette ?? recette.typeRecette,
            notes: notes ?? recette.notes,
            quantiteReference: quantiteReference ?? recette.quantiteReference,
            uniteReference: uniteReference ?? recette.uniteReference,
            diametre: diametre ?? recette.diametre,
            tempsRepos: tempsRepos ?? recette.tempsRepos,
            methodeRoulage: methodeRoulage ?? recette.methodeRoulage,
            tempsCuisson: tempsCuisson ?? recette.tempsCuisson,
            methodeSechage: methodeSechage ?? recette.methodeSechage,
            conservation: conservation ?? recette.conservation,
            resultats: resultats ?? recette.resultats,
            imagePath: imagePaths?.isNotEmpty == true ? imagePaths!.first : recette.imagePath,
            imageUrl: imageUrls?.isNotEmpty == true ? imageUrls!.first : recette.imageUrl,
          ),
        ),
      );
    }
  }

  void addIngredient(IngredientData ingredient) {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      final newIngredients = [...current.data.ingredients, ingredient.copyWith(ordre: current.data.ingredients.length + 1)];
      state = current.copyWith(data: current.data.copyWith(ingredients: newIngredients));
    }
  }

  void updateIngredient(int index, IngredientData ingredient) {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      final newIngredients = List<IngredientData>.from(current.data.ingredients);
      if (index >= 0 && index < newIngredients.length) {
        newIngredients[index] = ingredient.copyWith(ordre: index + 1);
        state = current.copyWith(data: current.data.copyWith(ingredients: newIngredients));
      }
    }
  }

  void removeIngredient(int index) {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      final newIngredients = List<IngredientData>.from(current.data.ingredients);
      if (index >= 0 && index < newIngredients.length) {
        newIngredients.removeAt(index);
        // Reorder
        for (int i = 0; i < newIngredients.length; i++) {
          newIngredients[i] = newIngredients[i].copyWith(ordre: i + 1);
        }
        state = current.copyWith(data: current.data.copyWith(ingredients: newIngredients));
      }
    }
  }

  void reorderIngredients(int oldIndex, int newIndex) {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      final newIngredients = List<IngredientData>.from(current.data.ingredients);
      if (oldIndex >= 0 && oldIndex < newIngredients.length && newIndex >= 0 && newIndex < newIngredients.length) {
        final item = newIngredients.removeAt(oldIndex);
        newIngredients.insert(newIndex, item);
        for (int i = 0; i < newIngredients.length; i++) {
          newIngredients[i] = newIngredients[i].copyWith(ordre: i + 1);
        }
        state = current.copyWith(data: current.data.copyWith(ingredients: newIngredients));
      }
    }
  }

  void addEtape(EtapeData etape) {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      final newEtapes = [...current.data.etapes, etape.copyWith(ordre: current.data.etapes.length + 1)];
      state = current.copyWith(data: current.data.copyWith(etapes: newEtapes));
    }
  }

  void updateEtape(int index, EtapeData etape) {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      final newEtapes = List<EtapeData>.from(current.data.etapes);
      if (index >= 0 && index < newEtapes.length) {
        newEtapes[index] = etape.copyWith(ordre: index + 1);
        state = current.copyWith(data: current.data.copyWith(etapes: newEtapes));
      }
    }
  }

  void removeEtape(int index) {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      final newEtapes = List<EtapeData>.from(current.data.etapes);
      if (index >= 0 && index < newEtapes.length) {
        newEtapes.removeAt(index);
        for (int i = 0; i < newEtapes.length; i++) {
          newEtapes[i] = newEtapes[i].copyWith(ordre: i + 1);
        }
        state = current.copyWith(data: current.data.copyWith(etapes: newEtapes));
      }
    }
  }

  void reorderEtapes(int oldIndex, int newIndex) {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      final newEtapes = List<EtapeData>.from(current.data.etapes);
      if (oldIndex >= 0 && oldIndex < newEtapes.length && newIndex >= 0 && newIndex < newEtapes.length) {
        final item = newEtapes.removeAt(oldIndex);
        newEtapes.insert(newIndex, item);
        for (int i = 0; i < newEtapes.length; i++) {
          newEtapes[i] = newEtapes[i].copyWith(ordre: i + 1);
        }
        state = current.copyWith(data: current.data.copyWith(etapes: newEtapes));
      }
    }
  }

  Future<void> save() async {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      state = const RecipeFormLoading();

      try {
        RecetteDetail remote;
        if (current.isEditing && current.editingId != null) {
          remote = await _repository.updateRecette(current.editingId!, _toUpdateRequest(current.data));
        } else {
          remote = await _repository.createRecette(_toCreateRequest(current.data));
        }

        // Sauvegarde locale après succès distant
        final localData = _remoteToLocal(remote);
        if (current.isEditing && current.editingId != null) {
          await _repository.updateRecetteLocal(current.editingId!, localData);
        } else {
          await _repository.createRecetteLocal(localData);
        }

        state = RecipeFormReady(data: _emptyRecipe());
      } catch (e) {
        state = RecipeFormError(e.toString());
        rethrow;
      }
    }
  }

  RecetteDetailData _remoteToLocal(RecetteDetail r) => RecetteDetailData(
        recette: RecetteData(
          id: r.id,
          nom: r.nom,
          description: r.description,
          categorie: r.categorie,
          objectif: r.objectif,
          statut: r.statut,
          typeRecette: r.typeRecette,
          diametre: r.diametre,
          version: r.version,
          dateCreation: r.dateCreation,
          dateModification: r.dateModification,
          isSynced: true,
          localId: null,
          serverId: r.id,
          imageUrl: r.imageUrl,
          imagePath: r.imagePath,
          notes: r.notes,
          quantiteReference: r.quantiteReference,
          uniteReference: r.uniteReference,
          tempsRepos: r.tempsRepos,
          methodeRoulage: r.methodeRoulage,
          tempsCuisson: r.tempsCuisson,
          methodeSechage: r.methodeSechage,
          conservation: r.conservation,
          resultats: r.resultats,
        ),
        ingredients: r.ingredients.map((i) => IngredientData(
          id: i.id,
          recetteId: r.id,
          nom: i.nom,
          categorie: i.categorie,
          quantite: i.quantite,
          unite: i.unite,
          ordre: i.ordre,
          notes: i.notes,
        )).toList(),
        etapes: r.etapes.map((e) => EtapeData(
          id: e.id,
          recetteId: r.id,
          ordre: e.ordre,
          description: e.description,
          duree: e.duree,
          temperature: e.temperature,
        )).toList(),
      );

  Future<void> saveRemote() async {
    if (state is RecipeFormReady) {
      final current = state as RecipeFormReady;
      state = const RecipeFormLoading();

      try {
        final request = _toCreateRequest(current.data);
        if (current.isEditing && current.editingId != null) {
          await _repository.updateRecette(current.editingId!, _toUpdateRequest(current.data));
        } else {
          await _repository.createRecette(request);
        }
        state = RecipeFormReady(data: _emptyRecipe());
      } catch (e) {
        state = RecipeFormError(e.toString());
        rethrow;
      }
    }
  }

  void reset() {
    state = const RecipeFormInitial();
  }

  RecetteDetailData _emptyRecipe() => RecetteDetailData(
    recette: RecetteData(
      id: 0,
      nom: '',
      statut: 'brouillon',
      version: 1,
      dateCreation: DateTime.now(),
      dateModification: DateTime.now(),
      isSynced: false,
    ),
    ingredients: [],
    etapes: [],
  );

  CreateRecetteRequest _toCreateRequest(RecetteDetailData data) => CreateRecetteRequest(
    nom: data.recette.nom,
    description: data.recette.description,
    categorie: data.recette.categorie,
    objectif: data.recette.objectif,
    statut: data.recette.statut,
    typeRecette: data.recette.typeRecette,
    notes: data.recette.notes,
    quantiteReference: data.recette.quantiteReference,
    uniteReference: data.recette.uniteReference,
    diametre: data.recette.diametre,
    tempsRepos: data.recette.tempsRepos,
    methodeRoulage: data.recette.methodeRoulage,
    tempsCuisson: data.recette.tempsCuisson,
    methodeSechage: data.recette.methodeSechage,
    conservation: data.recette.conservation,
    resultats: data.recette.resultats,
    imageUrl: data.recette.imageUrl,
    imagePath: data.recette.imagePath,
    ingredients: data.ingredients.map((i) => CreateIngredientRecetteRequest(
      nom: i.nom,
      categorie: i.categorie,
      quantite: i.quantite,
      unite: i.unite,
      ordre: i.ordre,
      notes: i.notes,
    )).toList(),
    etapes: data.etapes.map((e) => CreateEtapeRecetteRequest(
      ordre: e.ordre,
      description: e.description,
      duree: e.duree,
      temperature: e.temperature,
    )).toList(),
  );

  UpdateRecetteRequest _toUpdateRequest(RecetteDetailData data) => UpdateRecetteRequest(
    nom: data.recette.nom,
    description: data.recette.description,
    categorie: data.recette.categorie,
    objectif: data.recette.objectif,
    statut: data.recette.statut,
    typeRecette: data.recette.typeRecette,
    notes: data.recette.notes,
    quantiteReference: data.recette.quantiteReference,
    uniteReference: data.recette.uniteReference,
    diametre: data.recette.diametre,
    tempsRepos: data.recette.tempsRepos,
    methodeRoulage: data.recette.methodeRoulage,
    tempsCuisson: data.recette.tempsCuisson,
    methodeSechage: data.recette.methodeSechage,
    conservation: data.recette.conservation,
    resultats: data.recette.resultats,
    imageUrl: data.recette.imageUrl,
    imagePath: data.recette.imagePath,
    ingredients: data.ingredients.map((i) => CreateIngredientRecetteRequest(
      nom: i.nom,
      categorie: i.categorie,
      quantite: i.quantite,
      unite: i.unite,
      ordre: i.ordre,
      notes: i.notes,
    )).toList(),
    etapes: data.etapes.map((e) => CreateEtapeRecetteRequest(
      ordre: e.ordre,
      description: e.description,
      duree: e.duree,
      temperature: e.temperature,
    )).toList(),
  );
}