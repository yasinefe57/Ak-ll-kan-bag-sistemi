import '../../../core/security/privacy_masker.dart';

/// Çapraz eşleştirme (Cross-Match) laboratuvar aşamaları.
enum CrossMatchStatus {
  pending('Bekliyor'),
  compatible('Uyumlu'),
  incompatible('Uyumsuz'),
  readyForTransfusion('Transfüzyona Hazır');

  const CrossMatchStatus(this.label);

  final String label;
}

/// KVKK veri minimizasyonu: hasta adını maskeler (ör. "Ahmet Yılmaz" -> "A*** Y***").
String maskPatientName(String rawName) => PrivacyMasker.maskName(rawName);

/// 5070 Sayılı Elektronik İmza Kanunu kapsamında simüle edilmiş hekim onay damgası.
class ElectronicSignatureStamp {
  const ElectronicSignatureStamp({
    required this.signerName,
    required this.signedAt,
    required this.certificateSerial,
    required this.lawReference,
  });

  final String signerName;
  final DateTime signedAt;
  final String certificateSerial;
  final String lawReference;

  String get formattedTimestamp =>
      '${signedAt.day.toString().padLeft(2, '0')}.${signedAt.month.toString().padLeft(2, '0')}.${signedAt.year} '
      '${signedAt.hour.toString().padLeft(2, '0')}:${signedAt.minute.toString().padLeft(2, '0')}';

  String get stampText =>
      '$lawReference — $signerName / $formattedTimestamp (Seri: $certificateSerial)';
}

/// Hasta barkodu / protokol no ile doğrulanmış hastane kan istemi.
class HospitalBloodOrder {
  const HospitalBloodOrder({
    required this.id,
    required this.protocolNo,
    required this.patientMaskedName,
    required this.department,
    required this.bloodGroup,
    required this.units,
    required this.isCritical,
    required this.crossMatchStatus,
    required this.createdAt,
    required this.unitBarcode,
    this.eSignature,
    this.bedsideVerified = false,
    this.bedsideVerifiedAt,
    this.transfusionStarted = false,
    this.transfusionStartedAt,
    this.pastReactions = const [],
    this.detectedAntibodies = const [],
    this.unitAntigenTags = const [],
  });

  final String id;
  final String protocolNo;
  final String patientMaskedName;
  final String department;
  final String bloodGroup;
  final int units;
  final bool isCritical;
  final CrossMatchStatus crossMatchStatus;
  final DateTime createdAt;
  final String unitBarcode;
  final ElectronicSignatureStamp? eSignature;
  final bool bedsideVerified;
  final DateTime? bedsideVerifiedAt;
  final bool transfusionStarted;
  final DateTime? transfusionStartedAt;
  final List<String> pastReactions;
  final List<String> detectedAntibodies;
  final List<String> unitAntigenTags;

  /// Hastanın antikor profili ile adayın antijen etiketleri arasındaki çakışmaları döner.
  List<String> get conflictingAntigens {
    if (detectedAntibodies.isEmpty || unitAntigenTags.isEmpty) return const [];
    final conflicts = <String>[];
    final normalizedTags =
        unitAntigenTags.map((t) => t.toLowerCase().trim()).toList();
    for (final ab in detectedAntibodies) {
      final cleanAb = ab.toLowerCase().replaceFirst('anti-', '').trim();
      for (final tag in normalizedTags) {
        if (tag == '$cleanAb+' || tag == cleanAb) {
          conflicts.add(ab);
          break;
        }
      }
    }
    return conflicts;
  }

  bool get hasAntibodyConflict => conflictingAntigens.isNotEmpty;

  bool get canMarkReadyForTransfusion =>
      !hasAntibodyConflict &&
      crossMatchStatus != CrossMatchStatus.incompatible;

  /// Transfüzyon başlatma kilidi: Transfüzyona Hazır + Hasta Başı Doğrulandı + e-İmza.
  bool get canStartTransfusion =>
      crossMatchStatus == CrossMatchStatus.readyForTransfusion &&
      bedsideVerified &&
      eSignature != null;

  HospitalBloodOrder copyWith({
    CrossMatchStatus? crossMatchStatus,
    ElectronicSignatureStamp? eSignature,
    bool? bedsideVerified,
    DateTime? bedsideVerifiedAt,
    bool? transfusionStarted,
    DateTime? transfusionStartedAt,
    List<String>? pastReactions,
    List<String>? detectedAntibodies,
    List<String>? unitAntigenTags,
  }) {
    return HospitalBloodOrder(
      id: id,
      protocolNo: protocolNo,
      patientMaskedName: patientMaskedName,
      department: department,
      bloodGroup: bloodGroup,
      units: units,
      isCritical: isCritical,
      crossMatchStatus: crossMatchStatus ?? this.crossMatchStatus,
      createdAt: createdAt,
      unitBarcode: unitBarcode,
      eSignature: eSignature ?? this.eSignature,
      bedsideVerified: bedsideVerified ?? this.bedsideVerified,
      bedsideVerifiedAt: bedsideVerifiedAt ?? this.bedsideVerifiedAt,
      transfusionStarted: transfusionStarted ?? this.transfusionStarted,
      transfusionStartedAt: transfusionStartedAt ?? this.transfusionStartedAt,
      pastReactions: pastReactions ?? this.pastReactions,
      detectedAntibodies: detectedAntibodies ?? this.detectedAntibodies,
      unitAntigenTags: unitAntigenTags ?? this.unitAntigenTags,
    );
  }
}

/// Hastane kan bankası içi stok kaydı.
class HospitalStockItem {
  const HospitalStockItem({
    required this.bloodGroup,
    required this.availableUnits,
    required this.reservedUnits,
    required this.criticalThreshold,
  });

  final String bloodGroup;
  final int availableUnits;
  final int reservedUnits;
  final int criticalThreshold;

  bool get isCritical => availableUnits <= criticalThreshold;

  HospitalStockItem copyWith({
    int? availableUnits,
    int? reservedUnits,
  }) {
    return HospitalStockItem(
      bloodGroup: bloodGroup,
      availableUnits: availableUnits ?? this.availableUnits,
      reservedUnits: reservedUnits ?? this.reservedUnits,
      criticalThreshold: criticalThreshold,
    );
  }
}

/// Kontrollü kan bankası stok hareketi yönü.
enum StockMovementType {
  inbound('Stok Girişi (Kabul)'),
  outbound('Stok Çıkışı (Düşüm)');

  const StockMovementType(this.label);

  final String label;
}

/// Stok Girişi (Kabul) kaynak seçenekleri.
enum StockInboundSource {
  kizilayShipment('Kızılay Sevkiyatı'),
  interHospitalTransfer('Hastaneler Arası Transfer');

  const StockInboundSource(this.label);

  final String label;
}

/// Stok Çıkışı (Düşüm) gerekçe seçenekleri.
enum StockOutboundReason {
  patientTransfusion('Hasta Transfüzyonu'),
  interInstitutionalTransfer('Kurumlar Arası Transfer'),
  expiredDisposal('Miadı Dolmuş Fire/İmha');

  const StockOutboundReason(this.label);

  final String label;
}

/// Silinemez (immutable) hastane kan bankası stok hareketi denetim izi kaydı.
class HospitalStockMovementLog {
  const HospitalStockMovementLog({
    required this.id,
    required this.timestamp,
    required this.doctorName,
    required this.bloodGroup,
    required this.type,
    required this.units,
    required this.dinBarcode,
    required this.justification,
    this.expiryDate,
    this.inboundSource,
    this.outboundReason,
    this.patientProtocolNo,
    this.targetHospital,
    this.disposalNote,
  });

  final String id;
  final DateTime timestamp;
  final String doctorName;
  final String bloodGroup;
  final StockMovementType type;
  final int units;
  final String dinBarcode;
  final String justification;
  final DateTime? expiryDate;
  final StockInboundSource? inboundSource;
  final StockOutboundReason? outboundReason;
  final String? patientProtocolNo;
  final String? targetHospital;
  final String? disposalNote;

  bool get isInbound => type == StockMovementType.inbound;

  String get formattedTimestamp =>
      '${timestamp.day.toString().padLeft(2, '0')}.${timestamp.month.toString().padLeft(2, '0')}.${timestamp.year} '
      '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';

  String? get formattedExpiryDate {
    final exp = expiryDate;
    if (exp == null) return null;
    return '${exp.day.toString().padLeft(2, '0')}.${exp.month.toString().padLeft(2, '0')}.${exp.year}';
  }
}
