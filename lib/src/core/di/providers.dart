// Dependency Injection Providers
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:boilielab_mobile/src/core/network/api_config.dart';
import 'package:boilielab_mobile/src/core/network/api_service.dart';
import 'package:boilielab_mobile/src/core/network/dio_client.dart';
import 'package:boilielab_mobile/src/core/storage/secure_storage.dart';
import 'package:boilielab_mobile/src/core/database/app_database.dart';
import 'package:boilielab_mobile/src/features/recipes/data/recipe_repository.dart';
import 'package:boilielab_mobile/src/features/ingredients/data/ingredient_repository.dart';
import 'package:boilielab_mobile/src/features/sessions/data/session_repository.dart';
import 'package:boilielab_mobile/src/features/sync/data/sync_service.dart';
import 'package:boilielab_mobile/src/features/sync/domain/sync_history_state.dart';
import 'package:boilielab_mobile/src/features/sync/domain/sync_queue_state.dart';
import 'package:boilielab_mobile/src/features/sync/domain/sync_conflicts_state.dart';

// Core
final apiServiceProvider = Provider<ApiService>((ref) {
  final dio = ref.watch(dioProvider);
  return ApiService(dio: dio, baseUrl: ApiConfig.baseUrl);
});

// Features - Auth
// (Add auth providers here)

// Features - Recipes
final recipeRepositoryProvider = Provider<RecipeRepository>((ref) {
  final api = ref.watch(apiServiceProvider);
  final db = ref.watch(appDatabaseProvider);
  return RecipeRepository(api, db);
});

// Features - Ingredients
final ingredientRepositoryProvider = Provider<IngredientRepository>((ref) {
  final api = ref.watch(apiServiceProvider);
  final db = ref.watch(appDatabaseProvider);
  return IngredientRepository(api, db);
});

// Features - Sessions
final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  final api = ref.watch(apiServiceProvider);
  final db = ref.watch(appDatabaseProvider);
  return SessionRepository(api, db);
});

// Features - Sync
final syncServiceProvider = Provider<SyncService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final api = ref.watch(apiServiceProvider);
  final storage = ref.watch(secureStorageProvider);
  return SyncService(db, api, storage);
});

// Features - Sync History
final syncHistoryProvider = StateNotifierProvider<SyncHistoryNotifier, SyncHistoryState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return SyncHistoryNotifier(api);
});

// Features - Sync Queue
final syncQueueProvider = StateNotifierProvider<SyncQueueNotifier, SyncQueueState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return SyncQueueNotifier(api);
});

// Features - Sync Conflicts
final syncConflictsProvider = StateNotifierProvider<SyncConflictsNotifier, SyncConflictsState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return SyncConflictsNotifier(api);
});