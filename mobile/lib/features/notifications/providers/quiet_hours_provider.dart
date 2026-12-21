import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../request/models/blood_request_model.dart';
import '../models/notification_models.dart';

/// Bildirim Sessiz Saatler yapılandırması (varsayılan 23:00 – 08:00).
class QuietHoursSettings {
  const QuietHoursSettings({
    this.enabled = true,
    this.startHour = 23,
    this.startMinute = 0,
    this.endHour = 8,
    this.endMinute = 0,
    this.allowOwnBloodGroupCriticalOrCrisis = true,
  });

  final bool enabled;
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;

  /// "Sadece kendi kan grubumda Kritik / Afet çağrısı varsa sessiz saatleri aş"
  final bool allowOwnBloodGroupCriticalOrCrisis;

  String get formattedRange =>
      '${startHour.toString().padLeft(2, '0')}:${startMinute.toString().padLeft(2, '0')} – '
      '${endHour.toString().padLeft(2, '0')}:${endMinute.toString().padLeft(2, '0')}';

  /// Verilen zamanın sessiz saat aralığında olup olmadığını hesaplar.
  bool isWithinQuietWindow(DateTime time) {
    if (!enabled) return false;
    final currentMinutes = time.hour * 60 + time.minute;
    final startMinutes = startHour * 60 + startMinute;
    final endMinutes = endHour * 60 + endMinute;

    if (startMinutes == endMinutes) return false;
    if (startMinutes < endMinutes) {
      return currentMinutes >= startMinutes && currentMinutes < endMinutes;
    }
    // Gece yarısını aşan aralık (ör. 23:00 – 08:00)
    return currentMinutes >= startMinutes || currentMinutes < endMinutes;
  }

  QuietHoursSettings copyWith({
    bool? enabled,
    int? startHour,
    int? startMinute,
    int? endHour,
    int? endMinute,
    bool? allowOwnBloodGroupCriticalOrCrisis,
  }) {
    return QuietHoursSettings(
      enabled: enabled ?? this.enabled,
      startHour: startHour ?? this.startHour,
      startMinute: startMinute ?? this.startMinute,
      endHour: endHour ?? this.endHour,
      endMinute: endMinute ?? this.endMinute,
      allowOwnBloodGroupCriticalOrCrisis: allowOwnBloodGroupCriticalOrCrisis ??
          this.allowOwnBloodGroupCriticalOrCrisis,
    );
  }
}

/// Sessiz Saatler bildirim teslim kararı.
class QuietHoursDecision {
  const QuietHoursDecision({
    required this.shouldDeliverImmediately,
    required this.wasSuppressed,
    required this.bypassedQuietHours,
    required this.reason,
  });

  final bool shouldDeliverImmediately;
  final bool wasSuppressed;
  final bool bypassedQuietHours;
  final String reason;
}

class QuietHoursNotifier extends StateNotifier<QuietHoursSettings> {
  QuietHoursNotifier() : super(const QuietHoursSettings());

  void setEnabled(bool value) {
    state = state.copyWith(enabled: value);
  }

  void setRange({
    required int startHour,
    int startMinute = 0,
    required int endHour,
    int endMinute = 0,
  }) {
    state = state.copyWith(
      startHour: startHour.clamp(0, 23),
      startMinute: startMinute.clamp(0, 59),
      endHour: endHour.clamp(0, 23),
      endMinute: endMinute.clamp(0, 59),
    );
  }

  void setAllowOwnBloodGroupCriticalOrCrisis(bool value) {
    state = state.copyWith(allowOwnBloodGroupCriticalOrCrisis: value);
  }

  /// Gelen bir bildirimin sessiz saatlerde iletilip iletilmeyeceğine karar verir.
  QuietHoursDecision evaluateDelivery({
    required EmergencyCallNotification notification,
    required String? userBloodGroup,
    required bool isCrisisModeActive,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    if (!state.isWithinQuietWindow(current)) {
      return const QuietHoursDecision(
        shouldDeliverImmediately: true,
        wasSuppressed: false,
        bypassedQuietHours: false,
        reason: 'Sessiz saatler dışında — anında iletildi.',
      );
    }

    final sameBloodGroup = userBloodGroup != null &&
        userBloodGroup.trim().toUpperCase() ==
            notification.bloodGroup.trim().toUpperCase();
    final isCritical = notification.urgency == RequestUrgency.critical;

    if (state.allowOwnBloodGroupCriticalOrCrisis &&
        (isCrisisModeActive || (sameBloodGroup && isCritical))) {
      return QuietHoursDecision(
        shouldDeliverImmediately: true,
        wasSuppressed: false,
        bypassedQuietHours: true,
        reason: isCrisisModeActive
            ? 'Ulusal Afet/Kriz Modu aktif — sessiz saatler aşılarak anında iletildi.'
            : 'Kendi kan grubunuzda (${notification.bloodGroup}) KRİTİK çağrı — sessiz saatler aşıldı.',
      );
    }

    return const QuietHoursDecision(
      shouldDeliverImmediately: false,
      wasSuppressed: true,
      bypassedQuietHours: false,
      reason: 'Sessiz saatler aktif — bildirim sessiz kutuya alındı.',
    );
  }
}

final quietHoursProvider =
    StateNotifierProvider<QuietHoursNotifier, QuietHoursSettings>((ref) {
  return QuietHoursNotifier();
});
