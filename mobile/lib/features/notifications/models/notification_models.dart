import '../../auth/models/auth_models.dart';
import '../../request/models/blood_request_model.dart';

/// Rol bazlı izole bildirim kategorileri.
enum RoleNotificationCategory {
  // Bağışçı
  donorAppointment('Randevu'),
  donorEligibility('Teşekkür & Uygunluk'),
  donorEmergency('Acil Çağrı'),
  // Hastane / Hekim
  hospitalCrossMatch('Cross-Match'),
  hospitalTtlWarning('TTL Uyarısı'),
  hospitalCriticalStock('Kritik Stok'),
  hospitalCourier('Kurye & Transfer'),
  // Bakanlık / Komuta
  ministryRegionalStock('Bölgesel Stok'),
  ministrySuspiciousReport('Şüpheli İhbar'),
  ministryLookbackRecall('Lookback / Recall'),
  ministryDevopsIot('DevOps / IoT');

  const RoleNotificationCategory(this.label);
  final String label;
}

/// Bildirim önem derecesi.
enum RoleNotificationSeverity {
  info('Bilgi'),
  warning('Uyarı'),
  critical('Kritik');

  const RoleNotificationSeverity(this.label);
  final String label;
}

/// Rol bazlı izole bildirim kaydı.
/// Her bildirim yalnızca [targetRole] portalında görüntülenir.
class RoleNotificationItem {
  const RoleNotificationItem({
    required this.id,
    required this.targetRole,
    required this.category,
    required this.title,
    required this.message,
    required this.createdAt,
    this.severity = RoleNotificationSeverity.info,
    this.isRead = false,
    this.sourceLabel,
    this.referenceCode,
  });

  final String id;
  final AuthRole targetRole;
  final RoleNotificationCategory category;
  final String title;
  final String message;
  final DateTime createdAt;
  final RoleNotificationSeverity severity;
  final bool isRead;
  final String? sourceLabel;
  final String? referenceCode;

  RoleNotificationItem copyWith({bool? isRead}) {
    return RoleNotificationItem(
      id: id,
      targetRole: targetRole,
      category: category,
      title: title,
      message: message,
      createdAt: createdAt,
      severity: severity,
      isRead: isRead ?? this.isRead,
      sourceLabel: sourceLabel,
      referenceCode: referenceCode,
    );
  }
}

/// Gelen acil kan çağrısına bağışçının yanıt durumu.
enum NotificationResponseStatus {
  pending('Yanıt Bekliyor'),
  accepted('Kabul Edildi'),
  declined('Reddedildi');

  const NotificationResponseStatus(this.label);

  final String label;
}

/// Acil kan çağrısı bildirimi modeli.
/// KVKK gereği bağışçı iletişim bilgileri yalnızca [responseStatus]
/// `accepted` olduğunda ([contactShared] == true) paylaşılır.
class EmergencyCallNotification {
  const EmergencyCallNotification({
    required this.id,
    required this.requestId,
    required this.bloodGroup,
    required this.hospitalName,
    required this.approximateArea,
    required this.distanceKm,
    required this.urgency,
    required this.unitsNeeded,
    required this.receivedAt,
    this.responseStatus = NotificationResponseStatus.pending,
    this.isRead = false,
  });

  final String id;
  final String requestId;
  final String bloodGroup;
  final String hospitalName;
  final String approximateArea;
  final double distanceKm;
  final RequestUrgency urgency;
  final int unitsNeeded;
  final DateTime receivedAt;
  final NotificationResponseStatus responseStatus;
  final bool isRead;

  /// KVKK kuralı: Bağışçının iletişim bilgisi yalnızca talebi kabul ettiğinde paylaşılır.
  bool get contactShared =>
      responseStatus == NotificationResponseStatus.accepted;

  bool get isPending => responseStatus == NotificationResponseStatus.pending;

  EmergencyCallNotification copyWith({
    NotificationResponseStatus? responseStatus,
    bool? isRead,
  }) {
    return EmergencyCallNotification(
      id: id,
      requestId: requestId,
      bloodGroup: bloodGroup,
      hospitalName: hospitalName,
      approximateArea: approximateArea,
      distanceKm: distanceKm,
      urgency: urgency,
      unitsNeeded: unitsNeeded,
      receivedAt: receivedAt,
      responseStatus: responseStatus ?? this.responseStatus,
      isRead: isRead ?? this.isRead,
    );
  }

  factory EmergencyCallNotification.fromJson(Map<String, dynamic> json) {
    final statusStr = (json['response_status'] as String?) ?? 'pending';
    final status = switch (statusStr) {
      'accepted' => NotificationResponseStatus.accepted,
      'declined' => NotificationResponseStatus.declined,
      _ => NotificationResponseStatus.pending,
    };

    return EmergencyCallNotification(
      id: json['id'].toString(),
      requestId: (json['request_id'] ?? json['id']).toString(),
      bloodGroup: (json['blood_group'] ?? '0-') as String,
      hospitalName: (json['hospital_name'] ?? 'Acil Kan Merkezi') as String,
      approximateArea:
          (json['approximate_area'] ?? 'Yakın Hastane Bölgesi') as String,
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 1.5,
      urgency: RequestUrgency.fromApiValue(json['urgency_level'] as String?),
      unitsNeeded: (json['units_needed'] as num?)?.toInt() ?? 1,
      receivedAt: DateTime.tryParse((json['received_at'] ?? '') as String) ??
          DateTime.now(),
      responseStatus: status,
      isRead: (json['is_read'] as bool?) ?? false,
    );
  }
}
