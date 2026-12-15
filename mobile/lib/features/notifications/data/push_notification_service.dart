import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Arka plan acil kan bildirimi alındı: ${message.messageId}');
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _emergencyChannel =
      AndroidNotificationChannel(
    'acil_kan_cagrilari',
    'Acil Kan Çağrıları',
    description: 'Yakındaki acil kan bağışı talepleri için yüksek öncelikli bildirimler.',
    importance: Importance.max,
  );

  bool _initialized = false;

  Future<String?> initialize({
    void Function(RemoteMessage message)? onForegroundMessage,
    void Function(String token)? onTokenRefresh,
  }) async {
    if (_initialized) {
      return await _safeGetToken();
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );

    await _localNotifications.initialize(initSettings);

    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_emergencyChannel);

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        _showLocalNotification(message);
        onForegroundMessage?.call(message);
      });

      if (onTokenRefresh != null) {
        messaging.onTokenRefresh.listen(onTokenRefresh);
      }

      _initialized = true;
      return await _safeGetToken();
    } catch (e) {
      debugPrint('FCM başlatılamadı (Firebase yapılandırması eksik olabilir): $e');
      _initialized = true;
      return null;
    }
  }

  Future<String?> _safeGetToken() async {
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    await _localNotifications.show(
      notification.hashCode,
      notification.title ?? 'Acil Kan Çağrısı',
      notification.body ?? 'Yakınınızda acil kan ihtiyacı var.',
      NotificationDetails(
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
      ),
    );
  }
}
