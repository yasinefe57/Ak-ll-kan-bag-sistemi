enum NotificationCallStatus {
  pending,
  accepted,
  declined,
}

class EmergencyNotification {
  final String id;
  final String hospitalName;
  final String bloodGroup;
  final double distanceKm;
  final String urgencyLevel;
  final DateTime createdAt;
  final NotificationCallStatus status;

  const EmergencyNotification({
    required this.id,
    required this.hospitalName,
    required this.bloodGroup,
    required this.distanceKm,
    required this.urgencyLevel,
    required this.createdAt,
    this.status = NotificationCallStatus.pending,
  });

  EmergencyNotification copyWith({
    NotificationCallStatus? status,
  }) {
    return EmergencyNotification(
      id: id,
      hospitalName: hospitalName,
      bloodGroup: bloodGroup,
      distanceKm: distanceKm,
      urgencyLevel: urgencyLevel,
      createdAt: createdAt,
      status: status ?? this.status,
    );
  }
}
