enum UrgencyLevel {
  critical('Kritik', 'Hayati aciliyet • Anında bildirim'),
  high('Yüksek', 'Öncelikli ihtiyaç • 1 saat içinde'),
  normal('Normal', 'Planlı ihtiyaç • Gün içinde');

  const UrgencyLevel(this.label, this.description);

  final String label;
  final String description;
}

class BloodRequestPayload {
  const BloodRequestPayload({
    required this.bloodType,
    required this.urgencyLevel,
    required this.latitude,
    required this.longitude,
    required this.locationLabel,
  });

  final String bloodType;
  final UrgencyLevel urgencyLevel;
  final double latitude;
  final double longitude;
  final String locationLabel;

  Map<String, dynamic> toJson() => {
        'blood_type': bloodType,
        'urgency_level': urgencyLevel.name,
        'latitude': latitude,
        'longitude': longitude,
        'location_label': locationLabel,
      };
}

class BloodRequestResult {
  const BloodRequestResult({
    required this.requestId,
    required this.status,
    required this.message,
  });

  final String requestId;
  final String status;
  final String message;

  factory BloodRequestResult.fromJson(Map<String, dynamic> json) {
    return BloodRequestResult(
      requestId: json['id']?.toString() ?? 'REQ-LOCAL',
      status: json['status'] as String? ?? 'active',
      message: json['message'] as String? ??
          'Acil kan talebiniz yakın bağışçılara iletildi.',
    );
  }
}
