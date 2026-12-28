import 'package:latlong2/latlong.dart';

/// İl bazlı ulusal kan stoku ısı haritası kaydı.
class ProvinceStockStatus {
  const ProvinceStockStatus({
    required this.provinceName,
    required this.region,
    required this.location,
    required this.fillPercent,
    required this.criticalGroups,
    required this.dailyDonations,
    required this.activeHospitals,
    int? availableUnits,
  }) : _availableUnits = availableUnits;

  final String provinceName;
  final String region;
  final LatLng location;
  final int fillPercent;
  final List<String> criticalGroups;
  final int dailyDonations;
  final int activeHospitals;
  final int? _availableUnits;

  /// İl BKM'deki tahmini mevcut ünite sayısı (doluluk oranına bağlı, canlı güncellenir).
  int get availableUnits =>
      _availableUnits ?? (fillPercent * 0.7 + activeHospitals * 2).round();

  bool get isCritical => fillPercent <= 35;
  bool get isWarning => fillPercent > 35 && fillPercent <= 60;

  ProvinceStockStatus copyWith({
    int? fillPercent,
    int? availableUnits,
  }) {
    return ProvinceStockStatus(
      provinceName: provinceName,
      region: region,
      location: location,
      fillPercent: fillPercent ?? this.fillPercent,
      criticalGroups: criticalGroups,
      dailyDonations: dailyDonations,
      activeHospitals: activeHospitals,
      availableUnits: availableUnits ?? this.availableUnits,
    );
  }
}

/// İller arası transfer taşıma modu.
enum TransferTransportMode {
  coldChainRoad('Soğuk Zincir Kara Aracı', 78.0),
  airAmbulance('Hava Ambulansı / Helikopter', 235.0);

  const TransferTransportMode(this.label, this.averageSpeedKmH);

  final String label;
  final double averageSpeedKmH;
}

/// İller arası transfer için önerilen kaynak Bölge Kan Merkezi (BKM) seçeneği.
class TransferSourceCandidate {
  const TransferSourceCandidate({
    required this.provinceName,
    required this.bkmName,
    required this.availableUnits,
    required this.distanceKm,
    required this.fillPercent,
  });

  final String provinceName;
  final String bkmName;
  final int availableUnits;
  final int distanceKm;
  final int fillPercent;

  int estimatedMinutes(TransferTransportMode mode) {
    final prepMinutes = mode == TransferTransportMode.airAmbulance ? 15 : 18;
    final travelMinutes =
        ((distanceKm / mode.averageSpeedKmH) * 60).round().clamp(12, 960);
    return prepMinutes + travelMinutes;
  }

  String formattedEta(TransferTransportMode mode) {
    final totalMin = estimatedMinutes(mode);
    final h = totalMin ~/ 60;
    final m = totalMin % 60;
    if (h == 0) return '$m dk';
    if (m == 0) return '$h sa';
    return '$h sa $m dk';
  }
}

/// Mobil kan bağış aracı (Kan Otobüsü) rota ve yoğunluk modeli.
class BloodBusUnit {
  const BloodBusUnit({
    required this.id,
    required this.plateCode,
    required this.city,
    required this.district,
    required this.routeNote,
    required this.occupancyPercent,
    required this.isActive,
    required this.location,
  });

  final String id;
  final String plateCode;
  final String city;
  final String district;
  final String routeNote;
  final int occupancyPercent;
  final bool isActive;
  final LatLng location;

  BloodBusUnit copyWith({
    String? district,
    String? routeNote,
    int? occupancyPercent,
    bool? isActive,
  }) {
    return BloodBusUnit(
      id: id,
      plateCode: plateCode,
      city: city,
      district: district ?? this.district,
      routeNote: routeNote ?? this.routeNote,
      occupancyPercent: occupancyPercent ?? this.occupancyPercent,
      isActive: isActive ?? this.isActive,
      location: location,
    );
  }
}

/// Şehirlerarası acil kan transferi onay durumu.
enum IntercityTransferStatus {
  pending('Onay Bekliyor'),
  approved('Onaylandı'),
  rejected('Reddedildi');

  const IntercityTransferStatus(this.label);

  final String label;
}

/// Bakanlık Komuta Merkezi bekleyen şehirlerarası kan transfer talebi.
class IntercityTransferRequest {
  const IntercityTransferRequest({
    required this.id,
    required this.fromProvince,
    required this.toProvince,
    required this.bloodGroup,
    required this.componentType,
    required this.units,
    required this.priority,
    required this.status,
  });

  final String id;
  final String fromProvince;
  final String toProvince;
  final String bloodGroup;
  final String componentType;
  final int units;
  final String priority;
  final IntercityTransferStatus status;

  IntercityTransferRequest copyWith({
    IntercityTransferStatus? status,
  }) {
    return IntercityTransferRequest(
      id: id,
      fromProvince: fromProvince,
      toProvince: toProvince,
      bloodGroup: bloodGroup,
      componentType: componentType,
      units: units,
      priority: priority,
      status: status ?? this.status,
    );
  }
}

/// 7 bölgeyi kapsayan Acil Sevkiyat Önerisi (stoğu fazla ilden kritik ile).
class RegionalDispatchRecommendation {
  const RegionalDispatchRecommendation({
    required this.id,
    required this.region,
    required this.fromProvince,
    required this.fromFillPercent,
    required this.toProvince,
    required this.toFillPercent,
    required this.bloodGroup,
    required this.units,
    required this.componentType,
    required this.estimatedEta,
    this.dispatched = false,
  });

  final String id;
  final String region;
  final String fromProvince;
  final int fromFillPercent;
  final String toProvince;
  final int toFillPercent;
  final String bloodGroup;
  final int units;
  final String componentType;
  final String estimatedEta;
  final bool dispatched;

  RegionalDispatchRecommendation copyWith({bool? dispatched}) {
    return RegionalDispatchRecommendation(
      id: id,
      region: region,
      fromProvince: fromProvince,
      fromFillPercent: fromFillPercent,
      toProvince: toProvince,
      toFillPercent: toFillPercent,
      bloodGroup: bloodGroup,
      units: units,
      componentType: componentType,
      estimatedEta: estimatedEta,
      dispatched: dispatched ?? this.dispatched,
    );
  }
}

/// Ulusal Kriz Masası aktif soğuk zincir kan sevkiyatı kaydı.
class ActiveColdChainShipment {
  const ActiveColdChainShipment({
    required this.id,
    required this.fromProvince,
    required this.toProvince,
    required this.bloodGroup,
    required this.units,
    required this.componentType,
    required this.temperatureC,
    required this.etaText,
    required this.carrierLabel,
    this.isDisasterMobilization = false,
  });

  final String id;
  final String fromProvince;
  final String toProvince;
  final String bloodGroup;
  final int units;
  final String componentType;
  final double temperatureC;
  final String etaText;
  final String carrierLabel;
  final bool isDisasterMobilization;

  /// Standart eritrosit soğuk zincir aralığı: +2.0°C – +6.0°C.
  bool get isTempNormal => temperatureC >= 2.0 && temperatureC <= 6.0;
}

/// Afet / Kırmızı Alarm Modu (Simülasyon) mobilizasyon özeti.
class DisasterMobilizationRecord {
  const DisasterMobilizationRecord({
    required this.targetProvince,
    required this.mobilizedProvinces,
    required this.totalMobilizedUnits,
    required this.triggeredAt,
  });

  final String targetProvince;
  final List<String> mobilizedProvinces;
  final int totalMobilizedUnits;
  final DateTime triggeredAt;
}
