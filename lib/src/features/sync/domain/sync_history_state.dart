// Sync History State Management
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/core/network/api_service.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

final syncHistoryProvider = StateNotifierProvider<SyncHistoryNotifier, SyncHistoryState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return SyncHistoryNotifier(api);
});

@immutable
sealed class SyncHistoryState {
  const SyncHistoryState();
}

class SyncHistoryLoading extends SyncHistoryState {
  const SyncHistoryLoading();
}

class SyncHistoryLoaded extends SyncHistoryState {
  final List<SyncHistory> history;
  const SyncHistoryLoaded(this.history);
}

class SyncHistoryError extends SyncHistoryState {
  final String message;
  const SyncHistoryError(this.message);
}

class SyncHistoryNotifier extends StateNotifier<SyncHistoryState> {
  final ApiService _api;

  SyncHistoryNotifier(this._api) : super(const SyncHistoryLoading()) {
    loadHistory();
  }

  Future<void> loadHistory({String? appareil, int limit = 50}) async {
    state = const SyncHistoryLoading();
    try {
      final history = await _api.getSyncHistory(appareil: appareil, limit: limit);
      state = SyncHistoryLoaded(history);
    } catch (e) {
      state = SyncHistoryError(e.toString());
    }
  }

  void refresh() {
    loadHistory();
  }
}
