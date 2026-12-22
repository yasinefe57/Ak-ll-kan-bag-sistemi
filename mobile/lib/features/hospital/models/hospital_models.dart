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

  HospitalBloodOrder copyWith({
    CrossMatchStatus? crossMatchStatus,
    ElectronicSignatureStamp? eSignature,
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
