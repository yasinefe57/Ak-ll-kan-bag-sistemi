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
