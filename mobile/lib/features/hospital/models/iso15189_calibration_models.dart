/// Faz V2-14: ISO 15189 Merkez Akreditasyon, Cihaz Kalibrasyon & EQA Denetim Modelleri.

enum IsoDeviceType {
  refrigerator('Soğutucu Dolap'),
  centrifuge('Santrifüj'),
  screeningAnalyzer('Tarama Cihazı (NAT/ELISA)');

  const IsoDeviceType(this.label);
  final String label;
}

enum CalibrationStatus {
  valid('Kalibrasyon Geçerli'),
  dueSoon('Kalibrasyon Yaklaşıyor'),
  expiredBlocked('Kullanım Kısıtlı - Kalibrasyon Süresi Geçti');

  const CalibrationStatus(this.label);
  final String label;
}

enum EqaResult {
  passed('Geçti'),
  borderline('Sınırda'),
  failed('Başarısız');

  const EqaResult(this.label);
  final String label;
}

class IsoCalibrationDevice {
  const IsoCalibrationDevice({
    required this.id,
    required this.deviceCode,
    required this.name,
    required this.deviceType,
    required this.centerName,
    required this.lastCalibrationDate,
    required this.nextCalibrationDate,
    required this.eqaScorePercent,
    required this.eqaResult,
    required this.isUsageBlocked,
    required this.maintenanceNote,
  });

  final String id;
  final String deviceCode;
  final String name;
  final IsoDeviceType deviceType;
  final String centerName;
  final DateTime lastCalibrationDate;
  final DateTime nextCalibrationDate;
  final double eqaScorePercent;
  final EqaResult eqaResult;
  final bool isUsageBlocked;
  final String maintenanceNote;

  int daysRemaining([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(
      nextCalibrationDate.year,
      nextCalibrationDate.month,
      nextCalibrationDate.day,
    );
    return due.difference(today).inDays;
  }

  CalibrationStatus computeStatus([DateTime? reference]) {
    final remaining = daysRemaining(reference);
    if (remaining < 0 || isUsageBlocked) {
      return CalibrationStatus.expiredBlocked;
    }
    if (remaining <= 15) {
      return CalibrationStatus.dueSoon;
    }
    return CalibrationStatus.valid;
  }

  IsoCalibrationDevice copyWith({
    DateTime? lastCalibrationDate,
    DateTime? nextCalibrationDate,
    double? eqaScorePercent,
    EqaResult? eqaResult,
    bool? isUsageBlocked,
    String? maintenanceNote,
  }) {
    return IsoCalibrationDevice(
      id: id,
      deviceCode: deviceCode,
      name: name,
      deviceType: deviceType,
      centerName: centerName,
      lastCalibrationDate: lastCalibrationDate ?? this.lastCalibrationDate,
      nextCalibrationDate: nextCalibrationDate ?? this.nextCalibrationDate,
      eqaScorePercent: eqaScorePercent ?? this.eqaScorePercent,
      eqaResult: eqaResult ?? this.eqaResult,
      isUsageBlocked: isUsageBlocked ?? this.isUsageBlocked,
      maintenanceNote: maintenanceNote ?? this.maintenanceNote,
    );
  }
}

class Iso15189State {
  const Iso15189State({
    required this.devices,
    required this.lastAuditRunAt,
    required this.blockedDeviceIdsLogged,
  });

  final List<IsoCalibrationDevice> devices;
  final DateTime? lastAuditRunAt;
  final Set<String> blockedDeviceIdsLogged;

  int countByStatus(CalibrationStatus status, [DateTime? reference]) {
    return devices.where((d) => d.computeStatus(reference) == status).length;
  }

  double get accreditationScorePercent {
    if (devices.isEmpty) return 0;
    final avgEqa = devices.fold<double>(0, (s, d) => s + d.eqaScorePercent) /
        devices.length;
    final blockedPenalty =
        countByStatus(CalibrationStatus.expiredBlocked) * 6.5;
    final dueSoonPenalty = countByStatus(CalibrationStatus.dueSoon) * 1.5;
    return (avgEqa - blockedPenalty - dueSoonPenalty).clamp(0.0, 100.0);
  }

  Iso15189State copyWith({
    List<IsoCalibrationDevice>? devices,
    DateTime? lastAuditRunAt,
    Set<String>? blockedDeviceIdsLogged,
  }) {
    return Iso15189State(
      devices: devices ?? this.devices,
      lastAuditRunAt: lastAuditRunAt ?? this.lastAuditRunAt,
      blockedDeviceIdsLogged:
          blockedDeviceIdsLogged ?? this.blockedDeviceIdsLogged,
    );
  }
}
