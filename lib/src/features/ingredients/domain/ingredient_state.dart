// Ingredient State Management
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:boilielab_mobile/src/features/ingredients/data/ingredient_repository.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

final ingredientListProvider = StateNotifierProvider<IngredientListNotifier, IngredientListState>((ref) {
  final repository = ref.watch(ingredientRepositoryProvider);
  return IngredientListNotifier(repository);
});

final ingredientFormProvider = StateNotifierProvider<IngredientFormNotifier, IngredientFormState>((ref) {
  final repository = ref.watch(ingredientRepositoryProvider);
  return IngredientFormNotifier(repository);
});

// ==================== LIST STATE ====================
@immutable
sealed class IngredientListState {
  const IngredientListState();
}

class IngredientListLoading extends IngredientListState {
  const IngredientListLoading();
}

class IngredientListLoaded extends IngredientListState {
  final List<IngredientData> ingredients;
  final List<String> categories;
  final String? selectedCategory;
  final bool showLowStockOnly;

  const IngredientListLoaded({
    required this.ingredients,
    required this.categories,
    this.selectedCategory,
    this.showLowStockOnly = false,
  });

  IngredientListLoaded copyWith({
    List<IngredientData>? ingredients,
    List<String>? categories,
    String? selectedCategory,
    bool? showLowStockOnly,
  }) {
    return IngredientListLoaded(
      ingredients: ingredients ?? this.ingredients,
      categories: categories ?? this.categories,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      showLowStockOnly: showLowStockOnly ?? this.showLowStockOnly,
    );
  }
}

class IngredientListError extends IngredientListState {
  final String message;
  const IngredientListError(this.message);
}

class IngredientListNotifier extends StateNotifier<IngredientListState> {
  final IngredientRepository _repository;

  IngredientListNotifier(this._repository) : super(const IngredientListLoading()) {
    loadLocal();
  }

  Future<void> loadLocal({String? category, bool? showLowStockOnly}) async {
    state = const IngredientListLoading();
    try {
      final results = await Future.wait([
        _repository.getIngredientsLocal(categorie: category),
        _repository.getCategoriesLocal(),
      ]);
      final ingredients = results[0] as List<IngredientData>;
      final categories = results[1] as List<String>;

      var filtered = ingredients;
      if (showLowStockOnly == true) {
        filtered = ingredients.where((i) => i.isLowStock || i.isOutOfStock).toList();
      }

      state = IngredientListLoaded(
        ingredients: filtered,
        categories: categories,
        selectedCategory: category,
        showLowStockOnly: showLowStockOnly ?? false,
      );
    } catch (e) {
      state = IngredientListError(e.toString());
    }
  }

  Future<void> loadRemote() async {
    try {
      final ingredients = await _repository.getIngredients();
      // Local DB is updated via sync service
      loadLocal();
    } catch (e) {
      // Keep local data
    }
  }

  Future<void> refresh() async {
    await loadRemote();
  }

  void filterByCategory(String? category) {
    if (state is IngredientListLoaded) {
      final current = state as IngredientListLoaded;
      loadLocal(category: category, showLowStockOnly: current.showLowStockOnly);
    }
  }

  void toggleLowStockFilter() {
    if (state is IngredientListLoaded) {
      final current = state as IngredientListLoaded;
      loadLocal(category: current.selectedCategory, showLowStockOnly: !current.showLowStockOnly);
    }
  }

  Future<void> deleteIngredient(int id) async {
    try {
      await _repository.deleteIngredientLocal(id);
      if (state is IngredientListLoaded) {
        final current = state as IngredientListLoaded;
        state = current.copyWith(
          ingredients: current.ingredients.where((i) => i.id != id).toList(),
        );
      }
    } catch (e) {
      // Handle error
    }
  }
}

// ==================== FORM STATE ====================
@immutable
sealed class IngredientFormState {
  const IngredientFormState();
}

class IngredientFormInitial extends IngredientFormState {
  const IngredientFormInitial();
}

class IngredientFormLoading extends IngredientFormState {
  const IngredientFormLoading();
}

class IngredientFormReady extends IngredientFormState {
  final IngredientData data;
  final bool isEditing;

  const IngredientFormReady({
    required this.data,
    this.isEditing = false,
  });

  IngredientFormReady copyWith({
    IngredientData? data,
    bool? isEditing,
  }) {
    return IngredientFormReady(
      data: data ?? this.data,
      isEditing: isEditing ?? this.isEditing,
    );
  }
}

class IngredientFormError extends IngredientFormState {
  final String message;
  const IngredientFormError(this.message);
}

class IngredientFormNotifier extends StateNotifier<IngredientFormState> {
  final IngredientRepository _repository;

  IngredientFormNotifier(this._repository) : super(const IngredientFormInitial());

  void initNew() {
    state = IngredientFormReady(
      data: IngredientData(
        id: 0,
        nom: '',
        categorie: 'Farines et bases',
        uniteStock: 'kg',
        quantiteStock: 0,
        seuilAlerte: 1,
        dateCreation: DateTime.now(),
        dateModification: DateTime.now(),
        isSynced: false,
      ),
      isEditing: false,
    );
  }

  void initEdit(IngredientData data) {
    state = IngredientFormReady(data: data, isEditing: true);
  }

  void updateField({
    String? nom,
    String? categorie,
    String? uniteStock,
    double? quantiteStock,
    double? seuilAlerte,
  }) {
    if (state is IngredientFormReady) {
      final current = state as IngredientFormReady;
      final d = current.data;
      state = current.copyWith(
        data: d.copyWith(
          nom: nom ?? d.nom,
          categorie: categorie ?? d.categorie,
          uniteStock: uniteStock ?? d.uniteStock,
          quantiteStock: quantiteStock ?? d.quantiteStock,
          seuilAlerte: seuilAlerte ?? d.seuilAlerte,
        ),
      );
    }
  }

  Future<void> save() async {
    if (state is IngredientFormReady) {
      final current = state as IngredientFormReady;
      state = const IngredientFormLoading();

      try {
        if (current.isEditing) {
          await _repository.updateIngredientLocal(current.data.id, current.data);
        } else {
          await _repository.createIngredientLocal(current.data);
        }
        state = const IngredientFormInitial();
      } catch (e) {
        state = IngredientFormError(e.toString());
        rethrow;
      }
    }
  }

  void reset() {
    state = const IngredientFormInitial();
  }
}