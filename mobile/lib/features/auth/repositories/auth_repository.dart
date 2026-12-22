import 'package:dio/dio.dart';

import '../../../core/security/app_security_config.dart';
import '../models/auth_models.dart';

class _LocalAccount {
  const _LocalAccount({
    required this.email,
    required this.fullName,
    required this.password,
    required this.role,
    this.bloodGroup,
  });

  final String email;
  final String fullName;
  final String password;
  final AuthRole role;
  final String? bloodGroup;
}

/// Kimlik doğrulama ve üyelik deposu.
/// Öncelikle FastAPI `/auth/login` ve `/auth/register` uç noktalarını kullanır;
/// yerel sunucu kapalıysa yalnızca bağlantı hatalarında çevrimdışı bellek içi
/// doğrulama deposuna düşer.
class AuthRepository {
  AuthRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  final Map<String, _LocalAccount> _localAccounts = {
    'donor@kanbagisi.org': const _LocalAccount(
      email: 'donor@kanbagisi.org',
      fullName: 'Örnek Bağışçı',
      password: 'Donor1234!',
      role: AuthRole.donor,
      bloodGroup: '0-',
    ),
    'patient@kanbagisi.org': const _LocalAccount(
      email: 'patient@kanbagisi.org',
      fullName: 'Örnek Hasta',
      password: 'Patient1234!',
      role: AuthRole.patient,
      bloodGroup: 'A+',
    ),
    'hospital@kanbagisi.org': const _LocalAccount(
      email: 'hospital@kanbagisi.org',
      fullName: 'İstanbul Şehir Hastanesi',
      password: 'Hospital1234!',
      role: AuthRole.hospital,
    ),
  };

  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': normalizedEmail,
          'password': password,
        },
      );
      final data = response.data;
      if (data == null || data['access_token'] == null) {
        throw const AuthException('Sunucudan geçersiz giriş yanıtı alındı.');
      }
      final token = data['access_token'] as String;
      final role = AuthRole.fromApi(data['role'] as String?);
      String fullName = (data['full_name'] as String?) ?? '';
      String? bloodGroup = data['blood_group'] as String?;

      if (fullName.isEmpty) {
        try {
          final meResp = await _dio.get<Map<String, dynamic>>(
            '/auth/me',
            options: Options(headers: {'Authorization': 'Bearer $token'}),
          );
          final meData = meResp.data;
          if (meData != null) {
            fullName = (meData['full_name'] as String?) ?? normalizedEmail;
            bloodGroup ??= meData['blood_group'] as String?;
          }
        } catch (_) {
          fullName = normalizedEmail;
        }
      }

      return AuthUser(
        email: normalizedEmail,
        fullName: fullName.isEmpty ? normalizedEmail : fullName,
        role: role,
        accessToken: token,
        bloodGroup: bloodGroup,
      );
    } on DioException catch (e) {
      if (_isConnectionFailure(e)) {
        if (AppSecurityConfig.isDemoModeEnabled) {
          return _loginLocally(normalizedEmail, password);
        }
        throw const AuthException(
          'Sunucuya bağlanılamadı. Lütfen internet bağlantınızı kontrol edin.',
        );
      }
      throw AuthException(_extractErrorMessage(
        e,
        fallback: 'Giriş yapılamadı. E-posta ve parolanızı kontrol edin.',
      ));
    }
  }

  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
    required AuthRole role,
    String? bloodGroup,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedName = fullName.trim();
    final normalizedBlood =
        (bloodGroup == null || bloodGroup.trim().isEmpty) ? null : bloodGroup;

    try {
      await _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'full_name': trimmedName,
          'email': normalizedEmail,
          'password': password,
          'role': role.apiValue,
          if (normalizedBlood != null) 'blood_group': normalizedBlood,
        },
      );

      // Kayıt sonrası doğrudan oturum aç.
      return await login(email: normalizedEmail, password: password);
    } on DioException catch (e) {
      if (_isConnectionFailure(e)) {
        if (AppSecurityConfig.isDemoModeEnabled) {
          return _registerLocally(
            fullName: trimmedName,
            email: normalizedEmail,
            password: password,
            role: role,
            bloodGroup: normalizedBlood,
          );
        }
        throw const AuthException(
          'Sunucuya bağlanılamadı. Lütfen internet bağlantınızı kontrol edin.',
        );
      }
      throw AuthException(_extractErrorMessage(
        e,
        fallback: 'Kayıt işlemi tamamlanamadı. Bilgilerinizi kontrol edin.',
      ));
    }
  }

  AuthUser _loginLocally(String email, String password) {
    final account = _localAccounts[email];
    if (account == null || account.password != password) {
      throw const AuthException(
        'E-posta veya parola hatalı. Henüz hesabınız yoksa Üye Ol sekmesinden kayıt olabilirsiniz.',
      );
    }
    return AuthUser(
      email: account.email,
      fullName: account.fullName,
      role: account.role,
      accessToken: 'local-token-${account.email}',
      bloodGroup: account.bloodGroup,
      isOfflineSession: true,
    );
  }

  AuthUser _registerLocally({
    required String fullName,
    required String email,
    required String password,
    required AuthRole role,
    String? bloodGroup,
  }) {
    if (_localAccounts.containsKey(email)) {
      throw const AuthException(
        'Bu e-posta adresi ile kayıtlı bir kullanıcı zaten mevcut.',
      );
    }
    if (role == AuthRole.admin) {
      throw const AuthException(
        'Yönetici rolü doğrudan kayıt ile seçilemez.',
      );
    }

    final account = _LocalAccount(
      email: email,
      fullName: fullName,
      password: password,
      role: role,
      bloodGroup: bloodGroup,
    );
    _localAccounts[email] = account;

    return AuthUser(
      email: account.email,
      fullName: account.fullName,
      role: account.role,
      accessToken: 'local-token-${account.email}',
      bloodGroup: account.bloodGroup,
      isOfflineSession: true,
    );
  }

  bool _isConnectionFailure(DioException e) {
    if (e.response != null) return false;
    return e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.unknown;
  }

  String _extractErrorMessage(DioException e, {required String fallback}) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
      final message = data['message'];
      if (message is String && message.isNotEmpty) return message;
    }
    if (e.response?.statusCode == 401) {
      return 'E-posta veya parola hatalı.';
    }
    if (e.response?.statusCode == 409) {
      return 'Bu e-posta adresi ile kayıtlı bir kullanıcı zaten mevcut.';
    }
    if (e.response?.statusCode == 429) {
      return 'Çok fazla deneme yapıldı. Lütfen kısa bir süre sonra tekrar deneyin.';
    }
    return fallback;
  }
}
