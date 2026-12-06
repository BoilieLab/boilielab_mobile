// Sync Conflicts State Management
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/core/network/api_service.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

final syncConflictsProvider = StateNotifierProvider<SyncConflictsNotifier, SyncConflictsState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return SyncConflictsNotifier(api);
});

@immutable
sealed class SyncConflictsState {
  const SyncConflictsState();
}

class SyncConflictsLoading extends SyncConflictsState {
  const SyncConflictsLoading();
}

class SyncConflictsLoaded extends SyncConflictsState {
  final List<SyncConflict> conflicts;
  const SyncConflictsLoaded(this.conflicts);
}

class SyncConflictsError extends SyncConflictsState {
  final String message;
  const SyncConflictsError(this.message);
}

class SyncConflictsNotifier extends StateNotifier<SyncConflictsState> {
  final ApiService _api;

  SyncConflictsNotifier(this._api) : super(const SyncConflictsLoading()) {
    loadConflicts();
  }

  Future<void> loadConflicts({String? appareil, bool? resolved}) async {
    state = const SyncConflictsLoading();
    try {
      final conflicts = await _api.getConflicts(appareil: appareil, resolved: resolved);
      state = SyncConflictsLoaded(conflicts);
    } catch (e) {
      state = SyncConflictsError(e.toString());
    }
  }

  Future<void> resolveConflict(int id, String resolution, {Map<String, dynamic>? mergedData}) async {
    try {
      await _api.resolveConflict(id, ResolveConflictRequest(
        resolution: resolution,
        mergedData: mergedData,
      ));
      // Recharger après résolution
      loadConflicts();
    } catch (e) {
      state = SyncConflictsError(e.toString());
      rethrow;
    }
  }

  Future<void> dismissConflict(int id) async {
    try {
      await _api.dismissConflict(id);
      loadConflicts();
    } catch (e) {
      state = SyncConflictsError(e.toString());
      rethrow;
    }
  }

  void refresh() {
    loadConflicts();
  }
}
