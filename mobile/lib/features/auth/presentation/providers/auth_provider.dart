import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/providers.dart';
import '../../data/models/app_user.dart';
import '../../data/sources/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
  );
});

/// Нэвтрэлтийн төлөв.
sealed class AuthState {
  const AuthState();
}

/// Апп нээгдэх үед хадгалсан токеныг шалгаж байна.
class AuthLoading extends AuthState {
  const AuthLoading();
}

class Authenticated extends AuthState {
  const Authenticated(this.user);
  final AppUser user;
}

class Unauthenticated extends AuthState {
  const Unauthenticated([this.message]);
  final String? message;
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repository) : super(const AuthLoading()) {
    _restore();
  }

  final AuthRepository _repository;

  /// Апп нээгдэхэд хадгалсан токеноор сесс сэргээнэ.
  Future<void> _restore() async {
    if (!await _repository.hasSession) {
      state = const Unauthenticated();
      return;
    }
    try {
      state = Authenticated(await _repository.me());
    } on AppException {
      await _repository.logout();
      state = const Unauthenticated();
    }
  }

  Future<void> login(String email, String password) async {
    state = const AuthLoading();
    try {
      state = Authenticated(
        await _repository.login(email: email, password: password),
      );
    } on AppException catch (e) {
      state = Unauthenticated(e.message);
      rethrow;
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required String passwordConfirm,
    String? displayName,
  }) async {
    state = const AuthLoading();
    try {
      state = Authenticated(
        await _repository.register(
          email: email,
          password: password,
          passwordConfirm: passwordConfirm,
          displayName: displayName,
        ),
      );
    } on AppException catch (e) {
      state = Unauthenticated(e.message);
      rethrow;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const Unauthenticated();
  }

  Future<void> refreshUser() async {
    if (state is! Authenticated) return;
    try {
      state = Authenticated(await _repository.me());
    } on AppException {
      // Хуучин төлөвөө хадгална
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});

/// Нэвтэрсэн эсэх — виджетүүдэд хурдан шалгахад.
final isLoggedInProvider = Provider<bool>((ref) {
  return ref.watch(authProvider) is Authenticated;
});

/// Одоогийн хэрэглэгч (нэвтрээгүй бол null).
final currentUserProvider = Provider<AppUser?>((ref) {
  final state = ref.watch(authProvider);
  return state is Authenticated ? state.user : null;
});
