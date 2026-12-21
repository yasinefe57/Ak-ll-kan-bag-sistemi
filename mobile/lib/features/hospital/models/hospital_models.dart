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

  HospitalBloodOrder copyWith({
    CrossMatchStatus? crossMatchStatus,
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
