import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Aktif oturum JWT erişim belirteci (Authorization: Bearer ...).
final authTokenProvider = StateProvider<String?>((ref) => null);

String _resolveDefaultBaseUrl() {
  const configured = String.fromEnvironment('API_BASE_URL');
  if (configured.isNotEmpty) {
    if (kReleaseMode &&
        !configured.startsWith('https://') &&
        !configured.startsWith('http://127.0.0.1') &&
        !configured.startsWith('http://10.0.2.2')) {
      throw StateError(
        'Güvenlik Hatası: Canlı (release) derlemede API_BASE_URL https:// olmalıdır.',
      );
    }
    return configured;
  }
  if (kIsWeb) return 'http://127.0.0.1:8000';
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://127.0.0.1:8000';
}

/// Backend API istemcisi (Dio 5.7.0).
/// API adresi ortam değişkeninden (`--dart-define=API_BASE_URL=...`) okunur.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: _resolveDefaultBaseUrl(),
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 8),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = ref.read(authTokenProvider);
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ),
  );

  return dio;
});
