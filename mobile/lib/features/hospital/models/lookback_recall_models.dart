/// Bağış sonrası saptanan bulaşıcı hastalık veya kritik risk türleri.
enum LookbackRiskType {
  hbv('HBV Pozitifliği (Hepatit B)'),
  hcv('HCV Pozitifliği (Hepatit C)'),
  hiv('HIV Reaktif Tarama'),
  syphilis('Sifiliz (TPHA/RPR Pozitif)'),
  westNile('Batı Nil Virüsü Şüphesi'),
  bacterialContamination('Bakteriyel Kontaminasyon Riski');

  const LookbackRiskType(this.label);
  final String label;
}

/// Donörden ayrıştırılan kan bileşeni türleri.
enum BloodComponentType {
  erythrocyte('Eritrosit Süspansiyonu'),
  platelet('Trombosit Süspansiyonu'),
  plasma('Taze Donmuş Plazma (TDP)'),
  cryoprecipitate('Kriyopresipitat');

  const BloodComponentType(this.label);
  final String label;
}

/// Bileşenin geriye dönük izleme (Lookback) anındaki yaşam döngüsü durumu.
enum ComponentTraceStatus {
  inStock('Stokta'),
  transferred('Transfer Edildi'),
  transfused('Transfüze Edildi'),
  quarantined('Karantinada'),
  disposed('İmha Edildi');

  const ComponentTraceStatus(this.label);
  final String label;
}

/// Tek bir kan bileşeninin ISBT 128 izleme kaydı.
class LookbackComponentRecord {
  const LookbackComponentRecord({
    required this.isbtCode,
    required this.componentType,
    required this.donationDate,
    required this.locationName,
    required this.status,
    this.recipientMaskedProtocol,
    this.recipientDepartment,
    this.attendingPhysicianMasked,
    this.lookbackAlertSent = false,
  });

  final String isbtCode;
  final BloodComponentType componentType;
  final DateTime donationDate;
  final String locationName;
  final ComponentTraceStatus status;
  final String? recipientMaskedProtocol;
  final String? recipientDepartment;
  final String? attendingPhysicianMasked;
  final bool lookbackAlertSent;

  LookbackComponentRecord copyWith({
    ComponentTraceStatus? status,
    bool? lookbackAlertSent,
  }) {
    return LookbackComponentRecord(
      isbtCode: isbtCode,
      componentType: componentType,
      donationDate: donationDate,
      locationName: locationName,
      status: status ?? this.status,
      recipientMaskedProtocol: recipientMaskedProtocol,
      recipientDepartment: recipientDepartment,
      attendingPhysicianMasked: attendingPhysicianMasked,
      lookbackAlertSent: lookbackAlertSent ?? this.lookbackAlertSent,
    );
  }
}

/// Donör bağış engelleme (Deferral) türü.
enum DonorDeferralType {
  temporary('Geçici Red (Süreli Karantina)'),
  permanent('Kalıcı Red (Süresiz Bağış Engeli)');

  const DonorDeferralType(this.label);
  final String label;
}

/// Donör bazlı karantina ve bağış engeli kaydı.
class DonorDeferralRecord {
  const DonorDeferralRecord({
    required this.caseId,
    required this.donorMaskedCode,
    required this.donorMaskedName,
    required this.type,
    required this.reason,
    required this.deferredAt,
    required this.deferredByMasked,
    this.deferredUntil,
  });

  final String caseId;
  final String donorMaskedCode;
  final String donorMaskedName;
  final DonorDeferralType type;
  final String reason;
  final DateTime deferredAt;
  final String deferredByMasked;
  final DateTime? deferredUntil;

  bool get isPermanent => type == DonorDeferralType.permanent;

  String get formattedUntil {
    final dt = deferredUntil;
    if (dt == null) return 'Süresiz';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d.$m.${dt.year}';
  }

  String get donorPortalWarningMessage {
    if (isPermanent) {
      return 'Ulusal Hemovijilans / Lookback değerlendirmesi kapsamında hesabınıza süresiz bağış engeli (Kalıcı Red) uygulanmıştır. Gerekçe: $reason. Geçmiş bağışlarınızı görüntüleyebilirsiniz ancak yeni randevu ve acil talebe bağış işlemleri kilitlenmiştir.';
    }
    return 'Ulusal Hemovijilans / Lookback değerlendirmesi kapsamında $formattedUntil tarihine kadar geçici bağış karantinası (Geçici Red) uygulanmıştır. Gerekçe: $reason. Bu süre boyunca yeni randevu ve acil talebe bağış işlemleri kilitlenmiştir.';
  }
}

/// Donör bazlı Lookback / Acil Geri Çağırma (Recall) vakası.
class LookbackDonorCase {
  const LookbackDonorCase({
    required this.caseId,
    required this.donorMaskedCode,
    required this.donorMaskedName,
    required this.bloodGroup,
    required this.riskType,
    required this.detectedAt,
    required this.components,
    this.recallInitiated = false,
    this.recallTimestamp,
    this.initiatedByMasked,
    this.donorDeferral,
  });

  final String caseId;
  final String donorMaskedCode;
  final String donorMaskedName;
  final String bloodGroup;
  final LookbackRiskType riskType;
  final DateTime detectedAt;
  final List<LookbackComponentRecord> components;
  final bool recallInitiated;
  final DateTime? recallTimestamp;
  final String? initiatedByMasked;
  final DonorDeferralRecord? donorDeferral;

  bool get isDonorDeferred => donorDeferral != null;

  int get inStockCount =>
      components.where((c) => c.status == ComponentTraceStatus.inStock).length;

  int get transferredCount => components
      .where((c) => c.status == ComponentTraceStatus.transferred)
      .length;

  int get transfusedCount => components
      .where((c) => c.status == ComponentTraceStatus.transfused)
      .length;

  int get quarantinedCount => components
      .where((c) => c.status == ComponentTraceStatus.quarantined)
      .length;

  int get alertSentCount => components.where((c) => c.lookbackAlertSent).length;

  LookbackDonorCase copyWith({
    List<LookbackComponentRecord>? components,
    bool? recallInitiated,
    DateTime? recallTimestamp,
    String? initiatedByMasked,
    DonorDeferralRecord? donorDeferral,
  }) {
    return LookbackDonorCase(
      caseId: caseId,
      donorMaskedCode: donorMaskedCode,
      donorMaskedName: donorMaskedName,
      bloodGroup: bloodGroup,
      riskType: riskType,
      detectedAt: detectedAt,
      components: components ?? this.components,
      recallInitiated: recallInitiated ?? this.recallInitiated,
      recallTimestamp: recallTimestamp ?? this.recallTimestamp,
      initiatedByMasked: initiatedByMasked ?? this.initiatedByMasked,
      donorDeferral: donorDeferral ?? this.donorDeferral,
    );
  }
}

/// Tek tıkla Recall başlatma sonucu.
class LookbackRecallResult {
  const LookbackRecallResult({
    required this.caseId,
    required this.quarantinedCount,
    required this.recipientAlertsSent,
  });

  final String caseId;
  final int quarantinedCount;
  final int recipientAlertsSent;
}

/// Donör askıya alma / bağış engelleme sonucu.
class DonorDeferralActionResult {
  const DonorDeferralActionResult({
    required this.record,
    required this.quarantinedUnitsCount,
  });

  final DonorDeferralRecord record;
  final int quarantinedUnitsCount;
}
