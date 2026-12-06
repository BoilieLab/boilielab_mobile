// Session State Management
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:boilielab_mobile/src/features/sessions/data/session_repository.dart';
import 'package:boilielab_mobile/src/core/di/providers.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

final sessionListProvider = StateNotifierProvider<SessionListNotifier, SessionListState>((ref) {
  final repository = ref.watch(sessionRepositoryProvider);
  return SessionListNotifier(repository);
});

final sessionFormProvider = StateNotifierProvider<SessionFormNotifier, SessionFormState>((ref) {
  final repository = ref.watch(sessionRepositoryProvider);
  return SessionFormNotifier(repository);
});

// ==================== LIST STATE ====================
@immutable
sealed class SessionListState {
  const SessionListState();
}

class SessionListLoading extends SessionListState {
  const SessionListLoading();
}

class SessionListLoaded extends SessionListState {
  final List<SessionData> sessions;
  final int? filterRecetteId;

  const SessionListLoaded({
    required this.sessions,
    this.filterRecetteId,
  });

  SessionListLoaded copyWith({
    List<SessionData>? sessions,
    int? filterRecetteId,
  }) {
    return SessionListLoaded(
      sessions: sessions ?? this.sessions,
      filterRecetteId: filterRecetteId ?? this.filterRecetteId,
    );
  }
}

class SessionListError extends SessionListState {
  final String message;
  const SessionListError(this.message);
}

class SessionListNotifier extends StateNotifier<SessionListState> {
  final SessionRepository _repository;

  SessionListNotifier(this._repository) : super(const SessionListLoading()) {
    loadLocal();
  }

  Future<void> loadLocal({int? recetteId}) async {
    state = const SessionListLoading();
    try {
      final sessions = await _repository.getSessionsLocal(recetteId: recetteId);
      state = SessionListLoaded(sessions: sessions, filterRecetteId: recetteId);
    } catch (e) {
      state = SessionListError(e.toString());
    }
  }

  Future<void> loadRemote({int? recetteId}) async {
    try {
      await _repository.getSessions(recetteId: recetteId);
      loadLocal(recetteId: recetteId);
    } catch (e) {
      // Keep local
    }
  }

  Future<void> refresh() async {
    await loadRemote();
  }

  void filterByRecette(int? recetteId) {
    loadLocal(recetteId: recetteId);
  }

  Future<void> deleteSession(int id) async {
    try {
      await _repository.deleteSessionLocal(id);
      if (state is SessionListLoaded) {
        final current = state as SessionListLoaded;
        state = current.copyWith(
          sessions: current.sessions.where((s) => s.id != id).toList(),
        );
      }
    } catch (e) {
      // Handle error
    }
  }
}

// ==================== FORM STATE ====================
@immutable
sealed class SessionFormState {
  const SessionFormState();
}

class SessionFormInitial extends SessionFormState {
  const SessionFormInitial();
}

class SessionFormLoading extends SessionFormState {
  const SessionFormLoading();
}

class SessionFormReady extends SessionFormState {
  final SessionData data;
  final bool isEditing;

  const SessionFormReady({
    required this.data,
    this.isEditing = false,
  });

  SessionFormReady copyWith({
    SessionData? data,
    bool? isEditing,
  }) {
    return SessionFormReady(
      data: data ?? this.data,
      isEditing: isEditing ?? this.isEditing,
    );
  }
}

class SessionFormError extends SessionFormState {
  final String message;
  const SessionFormError(this.message);
}

class SessionFormNotifier extends StateNotifier<SessionFormState> {
  final SessionRepository _repository;

  SessionFormNotifier(this._repository) : super(const SessionFormInitial());

  void initNew({int? recetteId, String? recetteNom}) {
    state = SessionFormReady(
      data: SessionData(
        id: 0,
        recetteId: recetteId,
        recetteNom: recetteNom,
        dateSession: DateTime.now(),
        lieu: '',
        conditions: '',
        resultats: '',
        notes: '',
        dateCreation: DateTime.now(),
        dateModification: DateTime.now(),
        isSynced: false,
        imageUrl: null,
        imagePath: null,
      ),
      isEditing: false,
    );
  }

  void initEdit(SessionData data) {
    state = SessionFormReady(data: data, isEditing: true);
  }

  void updateField({
    int? recetteId,
    String? recetteNom,
    DateTime? dateSession,
    String? lieu,
    String? conditions,
    String? resultats,
    String? notes,
    String? imageUrl,
    String? imagePath,
  }) {
    if (state is SessionFormReady) {
      final current = state as SessionFormReady;
      final d = current.data;
      state = current.copyWith(
        data: d.copyWith(
          recetteId: recetteId ?? d.recetteId,
          recetteNom: recetteNom ?? d.recetteNom,
          dateSession: dateSession ?? d.dateSession,
          lieu: lieu ?? d.lieu,
          conditions: conditions ?? d.conditions,
          resultats: resultats ?? d.resultats,
          notes: notes ?? d.notes,
          imageUrl: imageUrl ?? d.imageUrl,
          imagePath: imagePath ?? d.imagePath,
        ),
      );
    }
  }

  Future<void> save() async {
    if (state is SessionFormReady) {
      final current = state as SessionFormReady;
      state = const SessionFormLoading();

      try {
        final api = _repository.api;
        if (current.isEditing) {
          // Mise à jour distante
          await api.updateSession(
            current.data.id,
            UpdateSessionRequest(
              recetteId: current.data.recetteId,
              dateSession: current.data.dateSession,
              lieu: current.data.lieu,
              conditions: current.data.conditions,
              resultats: current.data.resultats,
              notes: current.data.notes,
              imageUrl: current.data.imageUrl,
              imagePath: current.data.imagePath,
            ),
          );
          // Puis mise à jour locale
          await _repository.updateSessionLocal(current.data.id, current.data);
        } else {
          // Création distante
          final created = await api.createSession(CreateSessionRequest(
            recetteId: current.data.recetteId,
            dateSession: current.data.dateSession,
            lieu: current.data.lieu,
            conditions: current.data.conditions,
            resultats: current.data.resultats,
            notes: current.data.notes,
            imageUrl: current.data.imageUrl,
            imagePath: current.data.imagePath,
          ));
          // Mise à jour locale avec l'ID serveur
          final localData = current.data.copyWith(
            id: created.id,
            serverId: created.id,
            isSynced: true,
            dateCreation: created.dateCreation,
            dateModification: created.dateModification,
          );
          await _repository.createSessionLocal(localData);
        }
        state = const SessionFormInitial();
      } catch (e) {
        state = SessionFormError(e.toString());
        rethrow;
      }
    }
  }

  void reset() {
    state = const SessionFormInitial();
  }
}