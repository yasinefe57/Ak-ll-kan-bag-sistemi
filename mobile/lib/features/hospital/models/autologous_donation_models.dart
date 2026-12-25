enum AutologousStatus {
  scheduled('Planlandı'),
  collectedAndLocked('Alındı & Rezerve Kilitli'),
  readyForSurgery('Ameliyata Hazır'),
  used('Transfüze Edildi');

  const AutologousStatus(this.label);
  final String label;
}

class AutologousDonationRecord {
  const AutologousDonationRecord({
    required this.id,
    required this.maskedPatientName,
    required this.protocolNo,
    required this.bloodGroup,
    required this.plannedSurgeryDate,
    required this.unitBarcode,
    required this.collectedAt,
    required this.shelfLifeDays,
    required this.isReservationLocked,
    required this.hospitalName,
    required this.status,
  });

  final String id;
  final String maskedPatientName;
  final String protocolNo;
  final String bloodGroup;
  final DateTime plannedSurgeryDate;
  final String unitBarcode;
  final DateTime collectedAt;
  final int shelfLifeDays;
  final bool isReservationLocked;
  final String hospitalName;
  final AutologousStatus status;

  DateTime get expiryDate => collectedAt.add(Duration(days: shelfLifeDays));

  int remainingStorageDays([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final diff = expiryDate.difference(ref).inDays;
    return diff < 0 ? 0 : diff;
  }

  int daysUntilSurgery([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final diff = plannedSurgeryDate.difference(ref).inDays;
    return diff < 0 ? 0 : diff;
  }

  bool isAuthorizedForPatient(String candidateProtocolNo) =>
      !isReservationLocked ||
      candidateProtocolNo.trim().toUpperCase() ==
          protocolNo.trim().toUpperCase();
}
