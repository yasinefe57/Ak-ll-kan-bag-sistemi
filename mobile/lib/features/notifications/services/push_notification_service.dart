import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../request/models/blood_request_model.dart';
import '../models/notification_models.dart';

/// Arka plan / kapalı uygulama push bildirim işleyicisi (FCM top-level handler).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Firebase yapılandırma dosyası bulunmayan ortamlarda sessizce devam edilir.
  }
}

/// `firebase_messaging 15.1.3` ve `flutter_local_notifications 18.0.1`
/// tabanlı ön plan ve arka plan push bildirim servisi.
class PushNotificationService {
  PushNotificationService({
    FlutterLocalNotificationsPlugin? localNotifications,
  }) : _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _localNotifications;

  static const AndroidNotificationChannel _emergencyChannel =
      AndroidNotificationChannel(
    'emergency_blood_calls',
    'Acil Kan Çağrıları',
    description: 'Yakın çevredeki acil kan ihtiyaçları için yüksek öncelikli bildirimler.',
    importance: Importance.max,
  );

  bool _initialized = false;

  /// Ön plan ve arka plan push bildirim dinleyicilerini başlatır.
  /// [onTokenUpdated]: FCM token'ı backend'e güvenli şekilde iletir.
  /// [onEmergencyCallReceived]: Gelen acil çağrıyı Bildirim Merkezine ekler.
  Future<void> initialize({
    required Future<void> Function(String token) onTokenUpdated,
    required void Function(EmergencyCallNotification call)
        onEmergencyCallReceived,
  }) async {
    if (_initialized) return;
    _initialized = true;

    await _initializeLocalNotifications();

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        criticalAlert: true,
      );

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await onTokenUpdated(token);
      }

      messaging.onTokenRefresh.listen((newToken) {
        if (newToken.isNotEmpty) {
          onTokenUpdated(newToken);
        }
      });

      // Ön planda gelen acil çağrıları hem yerel bildirimle göster hem listeye ekle.
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final call = _mapRemoteMessage(message);
        onEmergencyCallReceived(call);
        showForegroundNotification(
          title: message.notification?.title ??
              'Acil ${call.bloodGroup} Kan İhtiyacı',
          body: message.notification?.body ??
              '${call.hospitalName} (${call.approximateArea}) için ${call.unitsNeeded} ünite kan aranıyor.',
        );
      });

      // Arka plandan bildirime tıklanarak uygulama açıldığında listeyi güncelle.
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        onEmergencyCallReceived(_mapRemoteMessage(message));
      });
    } catch (_) {
      // Firebase yapılandırılmamış yerel geliştirme/test ortamlarında uygulama
      // kesintisiz çalışmaya devam eder.
    }
  }

  Future<void> _initializeLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );

    try {
      await _localNotifications.initialize(settings);
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_emergencyChannel);
    } catch (_) {
      // Test veya desteklenmeyen platformlarda sessizce atlanır.
    }
  }

  /// Ön planda yerel push bildirimi gösterir.
  Future<void> showForegroundNotification({
    required String title,
    required String body,
  }) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _emergencyChannel.id,
        _emergencyChannel.name,
        channelDescription: _emergencyChannel.description,
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      await _localNotifications.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        details,
      );
    } catch (_) {
      // Platform eklentisi yoksa sessizce atlanır.
    }
  }

  EmergencyCallNotification _mapRemoteMessage(RemoteMessage message) {
    final data = message.data;
    return EmergencyCallNotification(
      id: message.messageId ?? 'fcm-${DateTime.now().millisecondsSinceEpoch}',
      requestId: (data['request_id'] ?? 'req-live').toString(),
      bloodGroup: (data['blood_group'] ?? '0-').toString(),
      hospitalName: (data['hospital_name'] ?? 'Acil Kan Merkezi').toString(),
      approximateArea:
          (data['approximate_area'] ?? 'Yakın Hastane Bölgesi').toString(),
      distanceKm: double.tryParse((data['distance_km'] ?? '1.5').toString()) ??
          1.5,
      urgency: RequestUrgency.fromApiValue(data['urgency_level']?.toString()),
      unitsNeeded: int.tryParse((data['units_needed'] ?? '1').toString()) ?? 1,
      receivedAt: message.sentTime ?? DateTime.now(),
    );
  }
}
