import 'package:latlong2/latlong.dart';

/// Desteklenen kan grupları.
const List<String> kBloodGroups = [
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  '0+',
  '0-',
];

/// Backend `UrgencyLevel` enum'u ile birebir uyumlu aciliyet seviyeleri.
enum RequestUrgency {
  normal('normal', 'Normal', 'Planlı veya 24 saat içi ihtiyaç'),
  urgent('urgent', 'Acil', 'Birkaç saat içinde kan gerekli'),
  critical('critical', 'Kritik', 'Hayati tehlike — hemen çağrı başlat');

  const RequestUrgency(this.apiValue, this.label, this.description);

  final String apiValue;
  final String label;
  final String description;

  static RequestUrgency fromApiValue(String? value) {
    return RequestUrgency.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => RequestUrgency.urgent,
    );
  }
}

/// 3 adımda oluşturulan acil kan talebi modeli.
class BloodRequestItem {
  const BloodRequestItem({
    required this.id,
    required this.hospitalName,
    required this.approximateArea,
    required this.bloodGroup,
    required this.unitsNeeded,
    required this.urgency,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    this.status = 'open',
    this.notes,
  });

  final String id;
  final String hospitalName;
  final String approximateArea;
  final String bloodGroup;
  final int unitsNeeded;
  final RequestUrgency urgency;
  final double latitude;
  final double longitude;
  final DateTime createdAt;
  final String status;
  final String? notes;

  LatLng get location => LatLng(latitude, longitude);

  Map<String, dynamic> toCreatePayload() {
    return {
      'hospital_name': hospitalName.trim(),
      'blood_group': bloodGroup,
      'units_needed': unitsNeeded,
      'urgency_level': urgency.apiValue,
      'latitude': latitude,
      'longitude': longitude,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }

  factory BloodRequestItem.fromJson(Map<String, dynamic> json) {
    return BloodRequestItem(
      id: json['id'].toString(),
      hospitalName: (json['hospital_name'] ?? 'Belirtilen Hastane') as String,
      approximateArea:
          (json['approximate_area'] ?? 'Hastane Bölgesi') as String,
      bloodGroup: (json['blood_group'] ?? '0+') as String,
      unitsNeeded: (json['units_needed'] as num?)?.toInt() ?? 1,
      urgency: RequestUrgency.fromApiValue(json['urgency_level'] as String?),
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '') as String) ??
          DateTime.now(),
      status: (json['status'] ?? 'open') as String,
      notes: json['notes'] as String?,
    );
  }
}
