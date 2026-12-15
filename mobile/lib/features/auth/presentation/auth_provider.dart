import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/token_storage.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final dioClientProvider = Provider<DioClient>((ref) {
  return DioClient(tokenStorage: ref.watch(tokenStorageProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    dioClient: ref.watch(dioClientProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
});

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});

/// Kimlik doğrulama durumunu yöneten Riverpod StateNotifier.
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repository) : super(const AuthState()) {
    _checkInitialSession();
  }

  final AuthRepository _repository;

  Future<void> _checkInitialSession() async {
    final hasSession = await _repository.hasSession();
    if (mounted) {
      state = state.copyWith(isAuthenticated: hasSession);
    }
  }

  void clearMessages() {
    if (state.errorMessage != null || state.successMessage != null) {
      state = state.copyWith(clearMessages: true);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    try {
      await _repository.login(email: email, password: password);
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        successMessage: 'Giriş başarılı.',
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    required String bloodType,
  }) async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    try {
      await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
        role: role.apiValue,
        bloodType: bloodType,
      );
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        successMessage: 'Hesabınız oluşturuldu.',
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<bool> requestPasswordReset({required String email}) async {
    state = state.copyWith(isLoading: true, clearMessages: true);
    try {
      await _repository.requestPasswordReset(email: email);
      state = state.copyWith(
        isLoading: false,
        successMessage:
            'Şifre sıfırlama bağlantısı e-posta adresinize gönderildi.',
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthState(isAuthenticated: false);
  }
}
