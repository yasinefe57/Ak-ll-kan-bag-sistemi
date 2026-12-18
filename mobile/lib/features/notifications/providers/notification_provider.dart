import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../donor/providers/donor_provider.dart';
import '../models/notification_models.dart';
import '../repositories/notification_repository.dart';
import '../services/push_notification_service.dart';

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  return PushNotificationService();
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(dio: ref.watch(dioProvider));
});

class NotificationCenterState {
  const NotificationCenterState({
    this.items = const [],
    this.showPendingOnly = false,
    this.isLoading = false,
    this.processingId,
    this.feedbackMessage,
  });

  final List<EmergencyCallNotification> items;
  final bool showPendingOnly;
  final bool isLoading;
  final String? processingId;
  final String? feedbackMessage;

  int get pendingCount => items.where((item) => item.isPending).length;

  List<EmergencyCallNotification> get visibleItems => showPendingOnly
      ? items.where((item) => item.isPending).toList()
      : items;

  NotificationCenterState copyWith({
    List<EmergencyCallNotification>? items,
    bool? showPendingOnly,
    bool? isLoading,
    String? processingId,
    bool clearProcessing = false,
    String? feedbackMessage,
    bool clearFeedback = false,
  }) {
    return NotificationCenterState(
      items: items ?? this.items,
      showPendingOnly: showPendingOnly ?? this.showPendingOnly,
      isLoading: isLoading ?? this.isLoading,
      processingId:
          clearProcessing ? null : (processingId ?? this.processingId),
      feedbackMessage:
          clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
    );
  }
}

class NotificationCenterNotifier
    extends StateNotifier<NotificationCenterState> {
  NotificationCenterNotifier({
    required NotificationRepository repository,
    required PushNotificationService pushService,
    required void Function(EmergencyCallNotification acceptedCall)
        onEmergencyAccepted,
  })  : _repository = repository,
        _pushService = pushService,
        _onEmergencyAccepted = onEmergencyAccepted,
        super(const NotificationCenterState());

  final NotificationRepository _repository;
  final PushNotificationService _pushService;
  final void Function(EmergencyCallNotification acceptedCall)
      _onEmergencyAccepted;

  /// Bildirim merkezini ve push bildirim dinleyicilerini başlatır.
  Future<void> initialize() async {
    await loadNotifications();
    await _pushService.initialize(
      onTokenUpdated: _repository.registerDeviceToken,
      onEmergencyCallReceived: addIncomingNotification,
    );
  }

  Future<void> loadNotifications({bool forceRefresh = false}) async {
    state = state.copyWith(isLoading: true, clearFeedback: true);
    try {
      final list = await _repository.fetchNotifications(
        forceRefresh: forceRefresh,
      );
      state = state.copyWith(items: list, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        feedbackMessage: 'Bildirimler yüklenemedi. Lütfen tekrar deneyin.',
      );
    }
  }

  void setPendingFilter(bool pendingOnly) {
    if (state.showPendingOnly == pendingOnly) return;
    state = state.copyWith(showPendingOnly: pendingOnly);
  }

  void addIncomingNotification(EmergencyCallNotification notification) {
    final exists = state.items.any((n) => n.id == notification.id);
    if (exists) return;
    state = state.copyWith(items: [notification, ...state.items]);
  }

  /// Gelen acil çağrıyı tek dokunuşla kabul veya reddetme.
  /// KVKK kuralı: Bağışçı iletişim bilgisi yalnızca `accept == true` olduğunda paylaşılır.
  Future<String> respondToNotification({
    required String notificationId,
    required bool accept,
  }) async {
    state = state.copyWith(processingId: notificationId, clearFeedback: true);
    try {
      await _repository.respondToCall(
        notificationId: notificationId,
        accept: accept,
      );

      EmergencyCallNotification? updatedCall;
      final updatedItems = state.items.map((item) {
        if (item.id != notificationId) return item;
        final next = item.copyWith(
          responseStatus: accept
              ? NotificationResponseStatus.accepted
              : NotificationResponseStatus.declined,
          isRead: true,
        );
        updatedCall = next;
        return next;
      }).toList();

      if (accept && updatedCall != null) {
        _onEmergencyAccepted(updatedCall!);
      }

      final message = accept
          ? 'Çağrıyı kabul ettiniz. İletişim bilgileriniz onayınızla hastane/talep sahibi ile paylaşıldı.'
          : 'Çağrı reddedildi. İletişim bilgileriniz gizli tutuldu.';

      state = state.copyWith(
        items: updatedItems,
        clearProcessing: true,
        feedbackMessage: message,
      );
      return message;
    } catch (_) {
      const errorMsg =
          'Yanıtınız iletilirken bir sorun oluştu. Lütfen tekrar deneyin.';
      state = state.copyWith(
        clearProcessing: true,
        feedbackMessage: errorMsg,
      );
      return errorMsg;
    }
  }
}

final notificationCenterProvider =
    StateNotifierProvider<NotificationCenterNotifier, NotificationCenterState>(
        (ref) {
  return NotificationCenterNotifier(
    repository: ref.watch(notificationRepositoryProvider),
    pushService: ref.watch(pushNotificationServiceProvider),
    onEmergencyAccepted: (accepted) {
      ref.read(donorDashboardProvider.notifier).recordAcceptedEmergencyDonation(
            hospitalName: accepted.hospitalName,
            approximateArea: accepted.approximateArea,
            bloodGroup: accepted.bloodGroup,
          );
    },
  );
});
