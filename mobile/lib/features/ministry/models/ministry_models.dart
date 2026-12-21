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
  });

  final String provinceName;
  final String region;
  final LatLng location;
  final int fillPercent;
  final List<String> criticalGroups;
  final int dailyDonations;
  final int activeHospitals;

  bool get isCritical => fillPercent <= 35;
  bool get isWarning => fillPercent > 35 && fillPercent <= 60;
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
