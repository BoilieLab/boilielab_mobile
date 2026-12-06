// Sync Queue State Management
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/core/network/api_service.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

final syncQueueProvider = StateNotifierProvider<SyncQueueNotifier, SyncQueueState>((ref) {
  final api = ref.watch(apiServiceProvider);
  return SyncQueueNotifier(api);
});

@immutable
sealed class SyncQueueState {
  const SyncQueueState();
}

class SyncQueueLoading extends SyncQueueState {
  const SyncQueueLoading();
}

class SyncQueueLoaded extends SyncQueueState {
  final List<SyncQueueItem> queue;
  const SyncQueueLoaded(this.queue);
}

class SyncQueueError extends SyncQueueState {
  final String message;
  const SyncQueueError(this.message);
}

class SyncQueueNotifier extends StateNotifier<SyncQueueState> {
  final ApiService _api;

  SyncQueueNotifier(this._api) : super(const SyncQueueLoading()) {
    loadQueue();
  }

  Future<void> loadQueue({String? appareil}) async {
    state = const SyncQueueLoading();
    try {
      final queue = await _api.getSyncQueue(appareil: appareil);
      state = SyncQueueLoaded(queue);
    } catch (e) {
      state = SyncQueueError(e.toString());
    }
  }

  void refresh() {
    loadQueue();
  }
}
