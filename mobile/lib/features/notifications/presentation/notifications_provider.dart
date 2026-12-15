import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/push_notification_service.dart';
import '../domain/notification_models.dart';

class NotificationsState {
  final bool isLoading;
  final String? errorMessage;
  final String? fcmToken;
  final List<EmergencyNotification> notifications;

  const NotificationsState({
    this.isLoading = false,
    this.errorMessage,
    this.fcmToken,
    this.notifications = const [],
  });

  NotificationsState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? fcmToken,
    List<EmergencyNotification>? notifications,
  }) {
    return NotificationsState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      fcmToken: fcmToken ?? this.fcmToken,
      notifications: notifications ?? this.notifications,
    );
  }
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  NotificationsNotifier() : super(const NotificationsState()) {
    _init();
  }

  Future<void> _init() async {
    await loadNotifications();
    final token = await PushNotificationService.instance.initialize(
      onForegroundMessage: (message) {
        final data = message.data;
        final incoming = EmergencyNotification(
          id: message.messageId ?? DateTime.now().millisecondsSinceEpoch.toString(),
          hospitalName: (data['hospital_name'] as String?) ?? 'Acil Kan Merkezi',
          bloodGroup: (data['blood_group'] as String?) ?? '0-',
          distanceKm: double.tryParse('${data['distance_km'] ?? 2.5}') ?? 2.5,
          urgencyLevel: (data['urgency'] as String?) ?? 'Kritik',
          createdAt: DateTime.now(),
        );
        state = state.copyWith(
          notifications: [incoming, ...state.notifications],
        );
      },
      onTokenRefresh: (newToken) {
        state = state.copyWith(fcmToken: newToken);
      },
    );

    if (token != null) {
      state = state.copyWith(fcmToken: token);
    }
  }

  Future<void> loadNotifications({bool forceRefresh = false}) async {
    if (!forceRefresh && state.notifications.isNotEmpty) {
      return; // Önbellekten hızlı sunum
    }

    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final items = [
        EmergencyNotification(
          id: 'notif-1',
          hospitalName: 'Ankara Şehir Hastanesi',
          bloodGroup: 'A+',
          distanceKm: 2.4,
          urgencyLevel: 'Çok Acil',
          createdAt: DateTime.now().subtract(const Duration(minutes: 12)),
        ),
        EmergencyNotification(
          id: 'notif-2',
          hospitalName: 'Gazi Üniversitesi Hastanesi',
          bloodGroup: '0-',
          distanceKm: 4.8,
          urgencyLevel: 'Acil',
          createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        ),
      ];
      state = state.copyWith(isLoading: false, notifications: items);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Bildirimler yüklenirken bir hata oluştu.',
      );
    }
  }

  void respondToCall(String notificationId, NotificationCallStatus decision) {
    final updated = state.notifications.map((item) {
      if (item.id == notificationId) {
        return item.copyWith(status: decision);
      }
      return item;
    }).toList();

    state = state.copyWith(notifications: updated);
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  return NotificationsNotifier();
});
