import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../blood_bank/providers/blood_bank_provider.dart';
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

  int get unreadCount => items.where((item) => !item.isRead).length;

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

  void markAllRead() {
    state = state.copyWith(
      items: [for (final item in state.items) item.copyWith(isRead: true)],
    );
  }

  void markRead(String id) {
    state = state.copyWith(
      items: [
        for (final item in state.items)
          if (item.id == id) item.copyWith(isRead: true) else item,
      ],
    );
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

/// Rol bazlı tamamen izole bildirim kutuları durumu.
/// Bağışçı, Hastane/Hekim ve Bakanlık/Komuta bildirimleri ayrı listelerde ve
/// ayrı filtrelerle yönetilir; bir rolün bildirimi başka bir rolde görünmez.
class RoleNotificationsState {
  const RoleNotificationsState({
    required this.donorItems,
    required this.hospitalItems,
    required this.ministryItems,
    this.donorFilter = 'all',
    this.hospitalFilter = 'all',
    this.ministryFilter = 'all',
  });

  final List<RoleNotificationItem> donorItems;
  final List<RoleNotificationItem> hospitalItems;
  final List<RoleNotificationItem> ministryItems;

  final String donorFilter;
  final String hospitalFilter;
  final String ministryFilter;

  List<RoleNotificationItem> itemsForRole(AuthRole role) {
    if (role.isHospital) return hospitalItems;
    if (role.isMinistry) return ministryItems;
    return donorItems;
  }

  String filterForRole(AuthRole role) {
    if (role.isHospital) return hospitalFilter;
    if (role.isMinistry) return ministryFilter;
    return donorFilter;
  }

  int unreadCountForRole(AuthRole role) =>
      itemsForRole(role).where((n) => !n.isRead).length;

  RoleNotificationsState copyWith({
    List<RoleNotificationItem>? donorItems,
    List<RoleNotificationItem>? hospitalItems,
    List<RoleNotificationItem>? ministryItems,
    String? donorFilter,
    String? hospitalFilter,
    String? ministryFilter,
  }) {
    return RoleNotificationsState(
      donorItems: donorItems ?? this.donorItems,
      hospitalItems: hospitalItems ?? this.hospitalItems,
      ministryItems: ministryItems ?? this.ministryItems,
      donorFilter: donorFilter ?? this.donorFilter,
      hospitalFilter: hospitalFilter ?? this.hospitalFilter,
      ministryFilter: ministryFilter ?? this.ministryFilter,
    );
  }
}

class RoleNotificationsNotifier extends StateNotifier<RoleNotificationsState> {
  RoleNotificationsNotifier() : super(_buildInitial());

  static RoleNotificationsState _buildInitial() {
    final now = DateTime.now();
    return RoleNotificationsState(
      donorItems: [
        RoleNotificationItem(
          id: 'dn-101',
          targetRole: AuthRole.donor,
          category: RoleNotificationCategory.donorEligibility,
          severity: RoleNotificationSeverity.info,
          title: 'Teşekkürler! Yeni Bağış İçin Uygunsunuz',
          message:
              'Son tam kan bağışınız üzerinden 90 gün geçti. Sağlığınız uygunsa yeniden bağış yaparak 3 hayata umut olabilirsiniz.',
          createdAt: now.subtract(const Duration(hours: 3)),
          sourceLabel: 'Bağışçı Sağlık Takibi',
        ),
        RoleNotificationItem(
          id: 'dn-102',
          targetRole: AuthRole.donor,
          category: RoleNotificationCategory.donorAppointment,
          severity: RoleNotificationSeverity.warning,
          title: 'Randevu Hatırlatma Kuralı (12 Saat Kala)',
          message:
              'Aktif randevularınızda 12 saat kala katılım onayı vermeniz slotun korunmasını sağlar.',
          createdAt: now.subtract(const Duration(hours: 9)),
          sourceLabel: 'MHRS Senkronizasyon',
          isRead: true,
        ),
      ],
      hospitalItems: [
        RoleNotificationItem(
          id: 'hn-201',
          targetRole: AuthRole.hospital,
          category: RoleNotificationCategory.hospitalCrossMatch,
          severity: RoleNotificationSeverity.info,
          title: 'Cross-Match Sonucu Hazır (PRT-****-8340)',
          message:
              'Hematoloji Servisi B- 1 Ünite istemi için çapraz eşleştirme uyumlu tamamlandı. Hasta başı doğrulama ve e-İmza bekliyor.',
          createdAt: now.subtract(const Duration(minutes: 18)),
          sourceLabel: 'Transfüzyon Laboratuvarı',
          referenceCode: 'ISBT-900311',
        ),
        RoleNotificationItem(
          id: 'hn-202',
          targetRole: AuthRole.hospital,
          category: RoleNotificationCategory.hospitalTtlWarning,
          severity: RoleNotificationSeverity.warning,
          title: '24 Saatlik TTL Süresi Dolmak Üzere',
          message:
              '0- Acil Servis doğrulanmış talebinin yayından kalkmasına 3 saatten az kaldı. İhtiyaç sürüyorsa TTL süresini yenileyin.',
          createdAt: now.subtract(const Duration(minutes: 45)),
          sourceLabel: 'Talep Güvenlik Motoru',
          referenceCode: 'req-101',
        ),
        RoleNotificationItem(
          id: 'hn-203',
          targetRole: AuthRole.hospital,
          category: RoleNotificationCategory.hospitalCriticalStock,
          severity: RoleNotificationSeverity.critical,
          title: 'Hastane İçi Kritik Stok Uyarısı: 0- ve AB-',
          message:
              '0- (4 Ünite) ve AB- (2 Ünite) mevcut stokları kritik eşik altında. Bölge Kan Merkezinden ikmal talebi önerilir.',
          createdAt: now.subtract(const Duration(hours: 1, minutes: 20)),
          sourceLabel: 'Hastane Kan Bankası',
        ),
        RoleNotificationItem(
          id: 'hn-204',
          targetRole: AuthRole.hospital,
          category: RoleNotificationCategory.hospitalCourier,
          severity: RoleNotificationSeverity.info,
          title: 'İller Arası Kan Transferi Kuryesi Yolda',
          message:
              'Ankara Bölge Kan Merkezinden sevk edilen 3 Ünite A- Eritrosit (Soğuk Zincir: 4.1°C) tahmini 35 dk içinde teslim edilecek.',
          createdAt: now.subtract(const Duration(hours: 2, minutes: 5)),
          sourceLabel: 'Soğuk Zincir Lojistik',
          referenceCode: 'TR-KRY-4418',
        ),
      ],
      ministryItems: [
        RoleNotificationItem(
          id: 'mn-301',
          targetRole: AuthRole.admin,
          category: RoleNotificationCategory.ministryRegionalStock,
          severity: RoleNotificationSeverity.critical,
          title: 'Bölgesel Kritik Stok Alarmı — Marmara & Ege',
          message:
              '0- ve A- kan grupları 3 günlük ulusal tampon eşiğinin altına düştü. Mobil kan otobüsü ve bölge takviyesi önerilir.',
          createdAt: now.subtract(const Duration(minutes: 12)),
          sourceLabel: 'Ulusal Stok İzleme (AI)',
        ),
        RoleNotificationItem(
          id: 'mn-302',
          targetRole: AuthRole.admin,
          category: RoleNotificationCategory.ministryLookbackRecall,
          severity: RoleNotificationSeverity.critical,
          title: 'Lookback / Recall Enfeksiyon Uyarısı',
          message:
              'DIN =G340126008124 numaralı ünite için doğrulama testi pozitif sinyal verdi. İlgili 2 hastane izole edildi.',
          createdAt: now.subtract(const Duration(minutes: 50)),
          sourceLabel: 'Ulusal Hemovijilans Ağı',
          referenceCode: 'RC-2026-089',
        ),
        RoleNotificationItem(
          id: 'mn-303',
          targetRole: AuthRole.admin,
          category: RoleNotificationCategory.ministryDevopsIot,
          severity: RoleNotificationSeverity.warning,
          title: 'DevOps / IoT Telemetri Gecikme Alarmı',
          message:
              'İzmir Bölge Soğuk Zincir Ağ Geçidi #4 (GW-IZM-04) 4 dakikadır paket göndermiyor. Yedek GSM hattına geçiş devrede.',
          createdAt: now.subtract(const Duration(hours: 1, minutes: 35)),
          sourceLabel: 'SIEM & IoT Komuta',
          referenceCode: 'GW-IZM-04',
        ),
      ],
    );
  }

  void addNotification(RoleNotificationItem item) {
    if (item.targetRole.isHospital) {
      state = state.copyWith(hospitalItems: [item, ...state.hospitalItems]);
    } else if (item.targetRole.isMinistry) {
      state = state.copyWith(ministryItems: [item, ...state.ministryItems]);
    } else {
      state = state.copyWith(donorItems: [item, ...state.donorItems]);
    }
  }

  void addMinistrySuspiciousReport({
    required String requestId,
    required String hospitalName,
    required String bloodGroup,
    required String reason,
    required String reporterName,
  }) {
    final now = DateTime.now();
    addNotification(
      RoleNotificationItem(
        id: 'mn-rep-${now.microsecondsSinceEpoch}',
        targetRole: AuthRole.admin,
        category: RoleNotificationCategory.ministrySuspiciousReport,
        severity: RoleNotificationSeverity.critical,
        title: 'Şüpheli Talep İhbarı ($bloodGroup • $hospitalName)',
        message:
            '$reporterName tarafından şüpheli talep ihbarı gönderildi. Gerekçe: $reason',
        createdAt: now,
        sourceLabel: 'Hastane Güvenlik İhbarı',
        referenceCode: requestId,
      ),
    );
  }

  void setFilter(AuthRole role, String filter) {
    if (role.isHospital) {
      state = state.copyWith(hospitalFilter: filter);
    } else if (role.isMinistry) {
      state = state.copyWith(ministryFilter: filter);
    } else {
      state = state.copyWith(donorFilter: filter);
    }
  }

  void markRead(AuthRole role, String id) {
    if (role.isHospital) {
      state = state.copyWith(
        hospitalItems: [
          for (final n in state.hospitalItems)
            if (n.id == id) n.copyWith(isRead: true) else n,
        ],
      );
    } else if (role.isMinistry) {
      state = state.copyWith(
        ministryItems: [
          for (final n in state.ministryItems)
            if (n.id == id) n.copyWith(isRead: true) else n,
        ],
      );
    } else {
      state = state.copyWith(
        donorItems: [
          for (final n in state.donorItems)
            if (n.id == id) n.copyWith(isRead: true) else n,
        ],
      );
    }
  }

  void markAllRead(AuthRole role) {
    if (role.isHospital) {
      state = state.copyWith(
        hospitalItems: [
          for (final n in state.hospitalItems) n.copyWith(isRead: true),
        ],
      );
    } else if (role.isMinistry) {
      state = state.copyWith(
        ministryItems: [
          for (final n in state.ministryItems) n.copyWith(isRead: true),
        ],
      );
    } else {
      state = state.copyWith(
        donorItems: [
          for (final n in state.donorItems) n.copyWith(isRead: true),
        ],
      );
    }
  }
}

final roleNotificationsProvider = StateNotifierProvider<
    RoleNotificationsNotifier, RoleNotificationsState>((ref) {
  return RoleNotificationsNotifier();
});

/// Aktif role göre tamamen izole okunmamış bildirim sayacı (zil rozeti).
final activeRoleUnreadNotificationCountProvider = Provider<int>((ref) {
  final role = ref.watch(authProvider.select((s) => s.user?.role ?? AuthRole.donor));
  final roleState = ref.watch(roleNotificationsProvider);
  if (role.isHospital) {
    return roleState.unreadCountForRole(AuthRole.hospital);
  }
  if (role.isMinistry) {
    return roleState.unreadCountForRole(AuthRole.admin);
  }
  // Bağışçı rolü: yalnızca bağışçıya ait acil çağrılar + randevu uyarıları + bağışçı bildirimleri
  final emergencyUnread = ref.watch(
    notificationCenterProvider.select((s) => s.unreadCount),
  );
  final appointmentUnread = ref.watch(
    bloodBankProvider.select((s) => s.unreadAlertCount),
  );
  return emergencyUnread +
      appointmentUnread +
      roleState.unreadCountForRole(AuthRole.donor);
});
