import '../../hemovigilance/services/isbt128_service.dart';

/// Kan bileşeni raf ömrü standartları.
enum BloodComponentShelfType {
  trombosit('Aferez Trombosit', 'P0102V00', 5, 2),
  eritrosit('Eritrosit Süspansiyonu', 'E0311V00', 42, 7),
  tdp('Taze Donmuş Plazma (TDP)', 'F0041V00', 365, 30);

  const BloodComponentShelfType(
    this.label,
    this.isbtProductCode,
    this.shelfLifeDays,
    this.fireWarningDays,
  );

  final String label;
  final String isbtProductCode;
  final int shelfLifeDays;
  final int fireWarningDays;
}

/// FEFO (Son Kullanma Tarihi Öncelikli) takibi yapılan hastane ünite kaydı.
class HospitalFefoUnit {
  const HospitalFefoUnit({
    required this.id,
    required this.isbtUnit,
    required this.componentType,
    required this.bloodGroup,
    required this.expiresAt,
    this.transferProposed = false,
  });

  final String id;
  final Isbt128Unit isbtUnit;
  final BloodComponentShelfType componentType;
  final String bloodGroup;
  final DateTime expiresAt;
  final bool transferProposed;

  int remainingDaysAt(DateTime now) {
    final diff = expiresAt.difference(now).inHours;
    if (diff <= 0) return 0;
    return (diff / 24).ceil();
  }

  bool isFireRiskAt(DateTime now) =>
      remainingDaysAt(now) <= componentType.fireWarningDays;

  HospitalFefoUnit copyWith({bool? transferProposed}) {
    return HospitalFefoUnit(
      id: id,
      isbtUnit: isbtUnit,
      componentType: componentType,
      bloodGroup: bloodGroup,
      expiresAt: expiresAt,
      transferProposed: transferProposed ?? this.transferProposed,
    );
  }
}

/// Yakındaki ihtiyaç sahibi hastane profili (FEFO transfer/takas hedefi).
class NearbyHospitalDemand {
  const NearbyHospitalDemand({
    required this.hospitalId,
    required this.hospitalName,
    required this.district,
    required this.distanceKm,
    required this.urgentBloodGroups,
    required this.neededUnits,
  });

  final String hospitalId;
  final String hospitalName;
  final String district;
  final double distanceKm;
  final List<String> urgentBloodGroups;
  final int neededUnits;
}

/// Hastaneler Arası Acil Transfer / Takas önerisi.
class FefoTransferSuggestion {
  const FefoTransferSuggestion({
    required this.unit,
    required this.targetHospital,
    required this.remainingDays,
    required this.priorityScore,
    required this.reason,
  });

  final HospitalFefoUnit unit;
  final NearbyHospitalDemand targetHospital;
  final int remainingDays;
  final int priorityScore;
  final String reason;
}
