// Auth State with Riverpod Notifier
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:boilielab_mobile/src/features/auth/data/auth_repository.dart';
import 'package:boilielab_mobile/src/shared/models/api_models.dart';

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthNotifier(repository);
});

@immutable
sealed class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  final User user;
  const AuthAuthenticated(this.user);
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthInitial()) {
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    state = const AuthLoading();
    try {
      final loggedIn = await _repository.isLoggedIn();
      if (loggedIn) {
        try {
          final user = await _repository.getMe();
          state = AuthAuthenticated(user);
        } catch (_) {
          // Token présent mais getMe() a échoué - on considère quand même l'utilisateur comme connecté
          state = AuthAuthenticated(User(
            id: 0,
            email: '',
            nom: '',
            role: '',
            actif: true,
            dateCreation: DateTime.now(),
          ));
        }
      } else {
        state = const AuthUnauthenticated();
      }
    } catch (e) {
      state = AuthUnauthenticated();
    }
  }

  Future<void> login(String email, String password) async {
    state = const AuthLoading();
    try {
      final response = await _repository.login(email: email, password: password);
      // Le token est déjà sauvegardé par _repository.login()
      // On utilise les infos utilisateur de la réponse, sinon un user minimal
      final user = response.user ?? User(
        id: 0,
        email: email,
        nom: '',
        role: '',
        actif: true,
        dateCreation: DateTime.now(),
      );
      state = AuthAuthenticated(user);
    } catch (e) {
      state = AuthError(e.toString());
      rethrow;
    }
  }

  Future<void> register(String email, String password, String nom) async {
    state = const AuthLoading();
    try {
      final response = await _repository.register(email: email, password: password, nom: nom);
      // Le token est déjà sauvegardé par _repository.register()
      final user = response.user ?? User(
        id: 0,
        email: email,
        nom: nom,
        role: '',
        actif: true,
        dateCreation: DateTime.now(),
      );
      state = AuthAuthenticated(user);
    } catch (e) {
      state = AuthError(e.toString());
      rethrow;
    }
  }

  Future<void> logout() async {
    state = const AuthLoading();
    await _repository.logout();
    state = const AuthUnauthenticated();
  }

  Future<void> refreshUser() async {
    try {
      final user = await _repository.getMe();
      state = AuthAuthenticated(user);
    } catch (e) {
      state = const AuthUnauthenticated();
    }
  }
}