import 'package:latlong2/latlong.dart';

/// Harita işaretçi kategorileri.
/// KVKK gereği bireysel bağışçıların tam konumu haritada asla gösterilmez;
/// yalnızca hastane, kan merkezi ve acil çağrıların yaklaşık bölge/hastane bilgisi yer alır.
enum MapMarkerCategory {
  hospital,
  bloodCenter,
  emergencyRequest,
}

/// Haritada gösterilen hafif işaretçi modeli (lightweight payload).
class MapMarkerItem {
  const MapMarkerItem({
    required this.id,
    required this.title,
    required this.approximateArea,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.bloodGroup,
    this.urgencyLevel,
    this.unitsNeeded,
    this.distanceKm,
  });

  final String id;
  final String title;

  /// KVKK uyumlu yalnızca semt / ilçe veya hastane yerleşkesi bilgisi.
  final String approximateArea;
  final MapMarkerCategory category;
  final double latitude;
  final double longitude;
  final String? bloodGroup;
  final String? urgencyLevel;
  final int? unitsNeeded;
  final double? distanceKm;

  LatLng get point => LatLng(latitude, longitude);

  String get categoryLabel {
    switch (category) {
      case MapMarkerCategory.hospital:
        return 'Hastane';
      case MapMarkerCategory.bloodCenter:
        return 'Kan Merkezi';
      case MapMarkerCategory.emergencyRequest:
        return 'Acil Çağrı';
    }
  }

  factory MapMarkerItem.fromJson(Map<String, dynamic> json) {
    final rawCategory = (json['category'] as String?) ?? 'emergency_request';
    final category = switch (rawCategory) {
      'hospital' => MapMarkerCategory.hospital,
      'blood_center' => MapMarkerCategory.bloodCenter,
      _ => MapMarkerCategory.emergencyRequest,
    };

    return MapMarkerItem(
      id: json['id'].toString(),
      title: (json['title'] ?? json['hospital_name'] ?? 'Kan Merkezi') as String,
      approximateArea:
          (json['approximate_area'] ?? json['district'] ?? 'Yaklaşık Bölge')
              as String,
      category: category,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      bloodGroup: json['blood_group'] as String?,
      urgencyLevel: json['urgency_level'] as String?,
      unitsNeeded: (json['units_needed'] as num?)?.toInt(),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
    );
  }
}
