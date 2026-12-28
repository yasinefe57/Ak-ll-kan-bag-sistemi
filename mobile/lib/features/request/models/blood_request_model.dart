import 'package:latlong2/latlong.dart';

/// Desteklenen kan grupları.
const List<String> kBloodGroups = [
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  '0+',
  '0-',
];

/// Talep formunda ve Hastane Portalında kullanılan standart bölümler/servisler.
const List<String> kHospitalDepartments = [
  'Acil Servis (Kırmızı Alan)',
  'Kalp ve Damar Cerrahisi',
  'Yoğun Bakım Ünitesi',
  'Hematoloji Servisi',
  'Kadın Doğum & Ameliyathane',
  'Genel Cerrahi',
  'Ortopedi ve Travmatoloji',
];

/// Backend `UrgencyLevel` enum'u ile birebir uyumlu aciliyet seviyeleri.
enum RequestUrgency {
  normal('normal', 'Normal', 'Planlı veya 24 saat içi ihtiyaç'),
  urgent('urgent', 'Acil', 'Birkaç saat içinde kan gerekli'),
  critical('critical', 'Kritik', 'Hayati tehlike — hemen çağrı başlat');

  const RequestUrgency(this.apiValue, this.label, this.description);

  final String apiValue;
  final String label;
  final String description;

  static RequestUrgency fromApiValue(String? value) {
    return RequestUrgency.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => RequestUrgency.urgent,
    );
  }
}

/// İki aşamalı hastane onayı ve anti-spam yaşam döngüsü durumları.
enum RequestVerificationStatus {
  pendingHospitalApproval(
    'pending_hospital_approval',
    'Hastane Onayı Bekliyor (Pending)',
  ),
  verifiedInstitutional(
    'verified_institutional',
    'Doğrulanmış Kurumsal Talep',
  ),
  rejected(
    'rejected',
    'Hastane Tarafından Reddedildi',
  ),
  archivedExpired(
    'archived_expired',
    '24 Saat TTL Doldu — Arşivlendi',
  ),
  hiddenSuspicious(
    'hidden_suspicious',
    'Şüpheli Bildirim Nedeniyle Gizlendi',
  ),
  fulfilledClosed(
    'fulfilled_closed',
    'İhtiyaç Karşılandı — Yayından Kaldırıldı',
  );

  const RequestVerificationStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static RequestVerificationStatus fromApiValue(String? value) {
    return RequestVerificationStatus.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => RequestVerificationStatus.verifiedInstitutional,
    );
  }
}

/// Doğrulama ve anti-spam kural ihlalleri için sade Türkçe istisna.
class RequestPolicyException implements Exception {
  const RequestPolicyException(this.message, {required this.code});

  final String message;
  final String code;

  @override
  String toString() => message;
}

/// 3 adımda oluşturulan acil kan talebi modeli.
class BloodRequestItem {
  const BloodRequestItem({
    required this.id,
    required this.hospitalName,
    required this.approximateArea,
    required this.bloodGroup,
    required this.unitsNeeded,
    this.unitsFulfilled = 0,
    required this.urgency,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    this.status = 'open',
    this.notes,
    this.department = 'Acil Servis (Kırmızı Alan)',
    this.protocolNo = '',
    this.requesterId,
    this.requesterNameMasked,
    this.verificationStatus = RequestVerificationStatus.verifiedInstitutional,
    this.lastRenewedAt,
    this.reportCount = 0,
    this.reportedBy = const [],
    this.rejectionReason,
    this.smsOtpVerified = false,
  });

  final String id;
  final String hospitalName;
  final String approximateArea;
  final String bloodGroup;
  final int unitsNeeded;
  final int unitsFulfilled;
  final RequestUrgency urgency;
  final double latitude;
  final double longitude;
  final DateTime createdAt;
  final String status;
  final String? notes;
  final String department;
  final String protocolNo;
  final String? requesterId;
  final String? requesterNameMasked;
  final RequestVerificationStatus verificationStatus;
  final DateTime? lastRenewedAt;
  final int reportCount;
  final List<String> reportedBy;
  final String? rejectionReason;
  final bool smsOtpVerified;

  static const int maxSuspiciousReportsBeforeHide = 3;
  static const Duration ttlDuration = Duration(hours: 24);
  static const Duration cooldownDuration = Duration(hours: 24);

  LatLng get location => LatLng(latitude, longitude);

  DateTime get effectiveRenewedAt => lastRenewedAt ?? createdAt;

  /// Yalnızca hastane tarafından onaylanmış ve 3 rapora ulaşmamış talepler yayında görünür.
  bool get isPubliclyVisible =>
      verificationStatus == RequestVerificationStatus.verifiedInstitutional &&
      reportCount < maxSuspiciousReportsBeforeHide;

  bool get isPendingApproval =>
      verificationStatus == RequestVerificationStatus.pendingHospitalApproval;

  /// Kullanıcı başına 1 aktif talep kuralı kapsamında sayılan durumlar.
  bool get isActiveForUserLimit =>
      verificationStatus == RequestVerificationStatus.pendingHospitalApproval ||
      verificationStatus == RequestVerificationStatus.verifiedInstitutional;

  /// 24 saat içinde hastane tarafından yenilenmediyse TTL süresi dolmuştur.
  bool isExpiredAt(DateTime now) =>
      now.difference(effectiveRenewedAt) >= ttlDuration;

  /// Yayından kalkmasına kalan TTL süresi.
  Duration remainingTtlAt([DateTime? now]) {
    final check = now ?? DateTime.now();
    final elapsed = check.difference(effectiveRenewedAt);
    final rem = ttlDuration - elapsed;
    return rem.isNegative ? Duration.zero : rem;
  }

  /// Örn. "24 sa 00 dk" veya "16 sa 40 dk".
  String formattedRemainingTtl({DateTime? now}) {
    final rem = remainingTtlAt(now);
    final hours = rem.inHours;
    final minutes = rem.inMinutes.remainder(60);
    return '$hours sa ${minutes.toString().padLeft(2, '0')} dk';
  }

  double get fulfillmentProgress => unitsNeeded <= 0
      ? 0
      : (unitsFulfilled / unitsNeeded).clamp(0.0, 1.0);

  BloodRequestItem copyWith({
    String? id,
    String? hospitalName,
    String? approximateArea,
    String? bloodGroup,
    int? unitsNeeded,
    int? unitsFulfilled,
    RequestUrgency? urgency,
    double? latitude,
    double? longitude,
    DateTime? createdAt,
    String? status,
    String? notes,
    String? department,
    String? protocolNo,
    String? requesterId,
    String? requesterNameMasked,
    RequestVerificationStatus? verificationStatus,
    DateTime? lastRenewedAt,
    int? reportCount,
    List<String>? reportedBy,
    String? rejectionReason,
    bool? smsOtpVerified,
  }) {
    return BloodRequestItem(
      id: id ?? this.id,
      hospitalName: hospitalName ?? this.hospitalName,
      approximateArea: approximateArea ?? this.approximateArea,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      unitsNeeded: unitsNeeded ?? this.unitsNeeded,
      unitsFulfilled: unitsFulfilled ?? this.unitsFulfilled,
      urgency: urgency ?? this.urgency,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      department: department ?? this.department,
      protocolNo: protocolNo ?? this.protocolNo,
      requesterId: requesterId ?? this.requesterId,
      requesterNameMasked: requesterNameMasked ?? this.requesterNameMasked,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      lastRenewedAt: lastRenewedAt ?? this.lastRenewedAt,
      reportCount: reportCount ?? this.reportCount,
      reportedBy: reportedBy ?? this.reportedBy,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      smsOtpVerified: smsOtpVerified ?? this.smsOtpVerified,
    );
  }

  Map<String, dynamic> toCreatePayload() {
    return {
      'hospital_name': hospitalName.trim(),
      'department': department.trim(),
      'protocol_no': protocolNo.trim().toUpperCase(),
      'blood_group': bloodGroup,
      'units_needed': unitsNeeded,
      'urgency_level': urgency.apiValue,
      'latitude': latitude,
      'longitude': longitude,
      'verification_status': verificationStatus.apiValue,
      'sms_otp_verified': smsOtpVerified,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }

  factory BloodRequestItem.fromJson(Map<String, dynamic> json) {
    return BloodRequestItem(
      id: json['id'].toString(),
      hospitalName: (json['hospital_name'] ?? 'Belirtilen Hastane') as String,
      approximateArea:
          (json['approximate_area'] ?? 'Hastane Bölgesi') as String,
      bloodGroup: (json['blood_group'] ?? '0+') as String,
      unitsNeeded: (json['units_needed'] as num?)?.toInt() ?? 1,
      unitsFulfilled: (json['units_fulfilled'] as num?)?.toInt() ?? 0,
      urgency: RequestUrgency.fromApiValue(json['urgency_level'] as String?),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '') as String) ??
          DateTime.now(),
      status: (json['status'] ?? 'open') as String,
      notes: json['notes'] as String?,
      department: (json['department'] ?? 'Acil Servis (Kırmızı Alan)') as String,
      protocolNo: (json['protocol_no'] ?? '') as String,
      requesterId: json['requester_id'] as String?,
      requesterNameMasked: json['requester_name_masked'] as String?,
      verificationStatus: RequestVerificationStatus.fromApiValue(
        json['verification_status'] as String?,
      ),
      lastRenewedAt: json['last_renewed_at'] != null
          ? DateTime.tryParse(json['last_renewed_at'] as String)
          : null,
      reportCount: (json['report_count'] as num?)?.toInt() ?? 0,
      rejectionReason: json['rejection_reason'] as String?,
      smsOtpVerified: (json['sms_otp_verified'] as bool?) ?? false,
    );
  }
}
