/// Harita üzerindeki nokta türleri.
/// Güvenlik gereği bağışçıların tam konumu gösterilmez; yalnızca hastane,
/// kan merkezi ve yaklaşık bölge bilgisi içeren acil çağrılar gösterilir.
enum MapPointType {
  hospital,
  bloodCenter,
  emergencyCall,
}

class MapMarkerItem {
  const MapMarkerItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.latitude,
    required this.longitude,
    this.bloodType,
    this.urgencyLevel,
    this.approximateArea,
    this.distanceKm,
  });

  final String id;
  final String title;
  final String subtitle;
  final MapPointType type;
  final double latitude;
  final double longitude;
  final String? bloodType;
  final String? urgencyLevel;
  final String? approximateArea;
  final double? distanceKm;

  factory MapMarkerItem.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] as String? ?? 'hospital').toLowerCase();
    final type = switch (rawType) {
      'blood_center' || 'bloodcenter' => MapPointType.bloodCenter,
      'emergency_call' || 'emergency' => MapPointType.emergencyCall,
      _ => MapPointType.hospital,
    };

    return MapMarkerItem(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? 'Bilinmeyen Nokta',
      subtitle: json['subtitle'] as String? ?? '',
      type: type,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 41.0082,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 28.9784,
      bloodType: json['blood_type'] as String?,
      urgencyLevel: json['urgency_level'] as String?,
      approximateArea: json['approximate_area'] as String?,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
    );
  }
}

class PaginatedMapResponse {
  const PaginatedMapResponse({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.hasMore,
  });

  final List<MapMarkerItem> items;
  final int page;
  final int pageSize;
  final bool hasMore;
}
