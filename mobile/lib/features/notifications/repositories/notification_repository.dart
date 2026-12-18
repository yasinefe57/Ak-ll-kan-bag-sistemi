import 'package:dio/dio.dart';

import '../../../core/cache/local_cache.dart';
import '../../request/models/blood_request_model.dart';
import '../models/notification_models.dart';

/// Bildirim geçmişini önbellekleyen, FCM token'ını güvenli şekilde güncelleyen
/// ve acil çağrı kabul/ret yanıtlarını gönderen depo.
class NotificationRepository {
  NotificationRepository({
    required Dio dio,
    LocalCache<List<EmergencyCallNotification>>? cache,
  })  : _dio = dio,
        _cache = cache ??
            LocalCache<List<EmergencyCallNotification>>(
              defaultTtl: const Duration(minutes: 3),
            );

  final Dio _dio;
  final LocalCache<List<EmergencyCallNotification>> _cache;

  static const _historyCacheKey = 'notifications_history';

  final List<EmergencyCallNotification> _localNotifications = [
    EmergencyCallNotification(
      id: 'notif-1',
      requestId: 'req-101',
      bloodGroup: '0-',
      hospitalName: 'İstanbul Tıp Fakültesi Hastanesi',
      approximateArea: 'Fatih / Çapa Bölgesi',
      distanceKm: 1.8,
      urgency: RequestUrgency.critical,
      unitsNeeded: 2,
      receivedAt: DateTime.now().subtract(const Duration(minutes: 8)),
    ),
    EmergencyCallNotification(
      id: 'notif-2',
      requestId: 'req-102',
      bloodGroup: '0-',
      hospitalName: 'Şişli Hamidiye Etfal Eğitim ve Araştırma Hastanesi',
      approximateArea: 'Şişli / Seyrantepe',
      distanceKm: 4.3,
      urgency: RequestUrgency.urgent,
      unitsNeeded: 1,
      receivedAt: DateTime.now().subtract(const Duration(minutes: 35)),
    ),
    EmergencyCallNotification(
      id: 'notif-3',
      requestId: 'req-098',
      bloodGroup: '0-',
      hospitalName: 'Türk Kızılay Kadıköy Kan Bağışı Merkezi',
      approximateArea: 'Kadıköy Rıhtım Bölgesi',
      distanceKm: 6.1,
      urgency: RequestUrgency.normal,
      unitsNeeded: 1,
      receivedAt: DateTime.now().subtract(const Duration(hours: 5)),
      responseStatus: NotificationResponseStatus.declined,
      isRead: true,
    ),
  ];

  /// Önbellekli bildirim geçmişini döndürür.
  Future<List<EmergencyCallNotification>> fetchNotifications({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = _cache.get(_historyCacheKey);
      if (cached != null) return cached;
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/notifications',
      );
      final data = response.data;
      if (data != null && data['items'] is List) {
        final items = (data['items'] as List)
            .whereType<Map<String, dynamic>>()
            .map(EmergencyCallNotification.fromJson)
            .toList();
        _cache.set(_historyCacheKey, items);
        return items;
      }
    } catch (_) {
      // Backend çevrimdışıysa yerel örnek bildirim listesi döndürülür.
    }

    final snapshot = List<EmergencyCallNotification>.unmodifiable(
      _localNotifications,
    );
    _cache.set(_historyCacheKey, snapshot);
    return snapshot;
  }

  /// Acil çağrıya tek dokunuşla kabul veya ret yanıtı gönderir.
  /// KVKK kuralı: `share_contact_info` yalnızca `accept == true` olduğunda `true` gönderilir.
  Future<void> respondToCall({
    required String notificationId,
    required bool accept,
  }) async {
    try {
      await _dio.post<void>(
        '/api/v1/notifications/$notificationId/respond',
        data: {
          'action': accept ? 'accept' : 'decline',
          'share_contact_info': accept,
        },
      );
    } catch (_) {
      // Çevrimdışı ortamda yerel durum güncellenir.
    }

    final idx = _localNotifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1) {
      _localNotifications[idx] = _localNotifications[idx].copyWith(
        responseStatus: accept
            ? NotificationResponseStatus.accepted
            : NotificationResponseStatus.declined,
        isRead: true,
      );
    }
    _cache.invalidate(_historyCacheKey);
  }

  /// FCM cihaz token'ını backend'de güvenli şekilde günceller.
  Future<void> registerDeviceToken(String fcmToken) async {
    if (fcmToken.trim().isEmpty) return;
    try {
      await _dio.put<void>(
        '/api/v1/notifications/token',
        data: {'fcm_token': fcmToken},
      );
    } catch (_) {
      // Ağ erişimi yoksa sonraki açılışta tekrar senkronize edilir.
    }
  }
}
