import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/token_storage.dart';

/// Kimlik doğrulama API işlemlerini yönetir.
class AuthRepository {
  AuthRepository({
    required DioClient dioClient,
    required TokenStorage tokenStorage,
  })  : _dio = dioClient.dio,
        _tokenStorage = tokenStorage;

  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<bool> hasSession() async {
    final token = await _tokenStorage.getAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'email': email.trim(), 'password': password},
      );
      await _saveTokensFromResponse(response.data);
    } on DioException catch (e) {
      throw AuthException(_mapDioError(e, 'Giriş yapılamadı.'));
    }
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    required String role,
    required String bloodType,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'full_name': fullName.trim(),
          'email': email.trim(),
          'password': password,
          'role': role,
          'blood_type': bloodType,
        },
      );
      await _saveTokensFromResponse(response.data);
    } on DioException catch (e) {
      throw AuthException(_mapDioError(e, 'Kayıt işlemi tamamlanamadı.'));
    }
  }

  Future<void> requestPasswordReset({required String email}) async {
    try {
      await _dio.post<void>(
        '/auth/password-reset',
        data: {'email': email.trim()},
      );
    } on DioException catch (e) {
      throw AuthException(
        _mapDioError(e, 'Şifre sıfırlama bağlantısı gönderilemedi.'),
      );
    }
  }

  Future<void> logout() => _tokenStorage.clearTokens();

  Future<void> _saveTokensFromResponse(Map<String, dynamic>? data) async {
    final accessToken = data?['access_token'] as String?;
    final refreshToken = data?['refresh_token'] as String?;
    if (accessToken == null || refreshToken == null) {
      throw const AuthException('Sunucudan geçersiz oturum yanıtı alındı.');
    }
    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  String _mapDioError(DioException e, String fallback) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'Sunucuya bağlanılamadı. İnternet bağlantınızı kontrol edin.';
    }
    final status = e.response?.statusCode;
    if (status == 401) {
      return 'E-posta veya şifre hatalı.';
    }
    if (status == 409) {
      return 'Bu e-posta adresi ile kayıtlı bir hesap zaten var.';
    }
    if (status == 429) {
      return 'Çok fazla deneme yaptınız. Lütfen biraz bekleyin.';
    }
    final detail = e.response?.data;
    if (detail is Map<String, dynamic> && detail['detail'] is String) {
      return detail['detail'] as String;
    }
    return fallback;
  }
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
}
