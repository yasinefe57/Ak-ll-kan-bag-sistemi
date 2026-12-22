import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/security/app_security_config.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/auth_models.dart';
import '../repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(dio: ref.watch(dioProvider));
});

class AuthState {
  const AuthState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
    this.infoMessage,
  });

  final AuthUser? user;
  final bool isLoading;
  final String? errorMessage;
  final String? infoMessage;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AuthUser? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repository, this._ref) : super(const AuthState());

  final AuthRepository _repository;
  final Ref _ref;

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final user = await _repository.login(email: email, password: password);
      _ref.read(authTokenProvider.notifier).state = user.accessToken;
      state = state.copyWith(
        user: user,
        isLoading: false,
        infoMessage: 'Hoş geldiniz, ${user.fullName}.',
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Giriş sırasında beklenmeyen bir hata oluştu.',
      );
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required AuthRole role,
    String? bloodGroup,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, clearInfo: true);
    try {
      final user = await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
        bloodGroup: bloodGroup,
      );
      _ref.read(authTokenProvider.notifier).state = user.accessToken;
      state = state.copyWith(
        user: user,
        isLoading: false,
        infoMessage: 'Üyeliğiniz oluşturuldu. Hoş geldiniz, ${user.fullName}!',
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Üyelik oluşturulurken beklenmeyen bir hata oluştu.',
      );
      return false;
    }
  }

  void logout() {
    _ref.read(authTokenProvider.notifier).state = null;
    state = const AuthState(
      infoMessage: 'Oturumunuz güvenli şekilde kapatıldı.',
    );
  }

  /// Sunum ve demo kolaylığı için roller arası anlık geçiş sağlar.
  /// Yalnızca geliştirme/demo modunda aktiftir; canlı derlemede devre dışıdır.
  void switchDemoRole(AuthRole role) {
    if (!AppSecurityConfig.isDemoModeEnabled) {
      state = state.copyWith(
        errorMessage: 'Demo rol değiştirme canlı ortamda devre dışıdır.',
      );
      return;
    }
    final demoUser = switch (role) {
      AuthRole.donor => const AuthUser(
          email: 'donor@kanbagisi.org',
          fullName: 'Örnek Bağışçı',
          role: AuthRole.donor,
          accessToken: 'demo-token-donor',
          bloodGroup: '0-',
          isOfflineSession: true,
        ),
      AuthRole.patient => const AuthUser(
          email: 'patient@kanbagisi.org',
          fullName: 'Örnek Hasta',
          role: AuthRole.patient,
          accessToken: 'demo-token-patient',
          bloodGroup: 'A+',
          isOfflineSession: true,
        ),
      AuthRole.hospital => const AuthUser(
          email: 'hospital@kanbagisi.org',
          fullName: 'Dr. Selin Arslan • İstanbul Şehir Hastanesi',
          role: AuthRole.hospital,
          accessToken: 'demo-token-hospital',
          isOfflineSession: true,
        ),
      AuthRole.admin => const AuthUser(
          email: 'admin@kanbagisi.org',
          fullName: 'Ulusal Kan Komuta Merkezi',
          role: AuthRole.admin,
          accessToken: 'demo-token-ministry',
          isOfflineSession: true,
        ),
    };

    _ref.read(authTokenProvider.notifier).state = demoUser.accessToken;
    state = AuthState(
      user: demoUser,
      infoMessage: '${role.label} görünümüne geçildi.',
    );
  }

  /// e-Devlet / e-Nabız 2 adımlı doğrulama akışı simülasyonu.
  /// Gerçek Bakanlık veya e-Devlet API'si çağrılmaz; yalnızca geliştirme/demo
  /// modunda format doğrulaması ve KVKK maskeli simülasyon oturumu oluşturur.
  bool loginWithEdevletSimulation({
    required String tckn,
    required String fullName,
    AuthRole role = AuthRole.donor,
    String? bloodGroup = '0-',
  }) {
    if (!AppSecurityConfig.isDemoModeEnabled) {
      state = state.copyWith(
        errorMessage:
            'e-Devlet simülasyon girişi canlı ortamda devre dışıdır.',
      );
      return false;
    }
    if (!PrivacyMasker.isValidTurkishId(tckn)) {
      state = state.copyWith(
        errorMessage: 'Geçerli 11 haneli bir T.C. Kimlik Numarası giriniz.',
      );
      return false;
    }

    final cleanName = fullName.trim().isEmpty ? 'Vatandaş Kullanıcı' : fullName.trim();
    final maskedTckn = PrivacyMasker.maskTckn(tckn);
    final tokenSuffix = DateTime.now().millisecondsSinceEpoch;
    final user = AuthUser(
      email: 'vatandas.${tckn.substring(7)}@enabiz.sim.tr',
      fullName: cleanName,
      role: role,
      accessToken: 'sim-edevlet-$tokenSuffix',
      bloodGroup: role.isInstitutional ? null : (bloodGroup ?? '0-'),
      isOfflineSession: true,
      isEdevletVerified: true,
      maskedTckn: maskedTckn,
      verificationBadgeLabel: 'e-Devlet / e-Nabız Doğrulandı (Simülasyon)',
    );

    _ref.read(authTokenProvider.notifier).state = user.accessToken;
    state = AuthState(
      user: user,
      infoMessage:
          'e-Devlet / e-Nabız (Simülasyon) kimlik doğrulaması tamamlandı. Hoş geldiniz, $cleanName.',
    );
    return true;
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearInfo: true);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider), ref);
});
