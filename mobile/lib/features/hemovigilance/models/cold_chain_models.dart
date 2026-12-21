/// Soğuk zincir sıcaklık ölçüm noktası.
class ColdChainSample {
  const ColdChainSample({
    required this.timestamp,
    required this.temperatureC,
  });

  final DateTime timestamp;
  final double temperatureC;

  bool isWithinSafeRange({double minC = 2.0, double maxC = 6.0}) {
    return temperatureC >= minC && temperatureC <= maxC;
  }
}

/// Eritrosit süspansiyonu soğuk zincir transfer ünitesi.
/// Hedef güvenli aralık: 2.0°C – 6.0°C.
class ColdChainTransferUnit {
  const ColdChainTransferUnit({
    required this.id,
    required this.unitBarcode,
    required this.bloodGroup,
    required this.componentName,
    required this.originCenter,
    required this.destinationHospital,
    required this.vehicleCode,
    required this.samples,
    this.minSafeC = 2.0,
    this.maxSafeC = 6.0,
    this.breachAcknowledged = false,
  });

  final String id;
  final String unitBarcode;
  final String bloodGroup;
  final String componentName;
  final String originCenter;
  final String destinationHospital;
  final String vehicleCode;
  final List<ColdChainSample> samples;
  final double minSafeC;
  final double maxSafeC;
  final bool breachAcknowledged;

  double get currentTempC => samples.isEmpty ? 4.0 : samples.last.temperatureC;

  bool get isCurrentlyBreached =>
      currentTempC < minSafeC || currentTempC > maxSafeC;

  bool get hasActiveAlarm => isCurrentlyBreached && !breachAcknowledged;

  String get statusLabel {
    if (currentTempC < minSafeC) {
      return 'SOĞUK İHLALİ (< ${minSafeC.toStringAsFixed(1)}°C)';
    }
    if (currentTempC > maxSafeC) {
      return 'SICAKLIK İHLALİ (> ${maxSafeC.toStringAsFixed(1)}°C)';
    }
    return 'Güvenli Aralıkta (2–6°C)';
  }

  ColdChainTransferUnit copyWith({
    List<ColdChainSample>? samples,
    bool? breachAcknowledged,
  }) {
    return ColdChainTransferUnit(
      id: id,
      unitBarcode: unitBarcode,
      bloodGroup: bloodGroup,
      componentName: componentName,
      originCenter: originCenter,
      destinationHospital: destinationHospital,
      vehicleCode: vehicleCode,
      samples: samples ?? this.samples,
      minSafeC: minSafeC,
      maxSafeC: maxSafeC,
      breachAcknowledged: breachAcknowledged ?? this.breachAcknowledged,
    );
  }
}

/// Soğuk zincir ihlal alarm kaydı.
class ColdChainAlert {
  const ColdChainAlert({
    required this.id,
    required this.unitId,
    required this.unitBarcode,
    required this.destinationHospital,
    required this.temperatureC,
    required this.triggeredAt,
    required this.message,
    this.isResolved = false,
  });

  final String id;
  final String unitId;
  final String unitBarcode;
  final String destinationHospital;
  final double temperatureC;
  final DateTime triggeredAt;
  final String message;
  final bool isResolved;

  ColdChainAlert copyWith({bool? isResolved}) {
    return ColdChainAlert(
      id: id,
      unitId: unitId,
      unitBarcode: unitBarcode,
      destinationHospital: destinationHospital,
      temperatureC: temperatureC,
      triggeredAt: triggeredAt,
      message: message,
      isResolved: isResolved ?? this.isResolved,
    );
  }
}

/// Bağış sonrası 24 saatlik yan etki / durum semptomları.
enum PostDonationSymptom {
  dizziness('Baş dönmesi'),
  bruising('Morarma / Hematom'),
  fatigue('Halsizlik'),
  nauseaFaint('Bulantı / Bayılma hissi'),
  needlePain('İğne yerinde ağrı'),
  feelingGood('Kendimi iyi hissediyorum');

  const PostDonationSymptom(this.label);
  final String label;
}

/// Yan etki şiddet seviyesi.
enum PostDonationSeverity {
  mild('Hafif'),
  moderate('Orta'),
  urgent('Acil');

  const PostDonationSeverity(this.label);
  final String label;
}

/// Bağış sonrası 24 saat içinde gönderilen tıbbi güvenlik bildirimi.
class PostDonationReport {
  const PostDonationReport({
    required this.id,
    required this.donationId,
    required this.donorNameMasked,
    required this.bloodGroup,
    required this.symptoms,
    required this.severity,
    required this.note,
    required this.reportedAt,
    required this.medicalGuidance,
    this.reviewedByHospital = false,
  });

  final String id;
  final String donationId;
  final String donorNameMasked;
  final String bloodGroup;
  final List<PostDonationSymptom> symptoms;
  final PostDonationSeverity severity;
  final String note;
  final DateTime reportedAt;
  final String medicalGuidance;
  final bool reviewedByHospital;

  bool get isWellnessOnly =>
      symptoms.length == 1 && symptoms.first == PostDonationSymptom.feelingGood;

  PostDonationReport copyWith({bool? reviewedByHospital}) {
    return PostDonationReport(
      id: id,
      donationId: donationId,
      donorNameMasked: donorNameMasked,
      bloodGroup: bloodGroup,
      symptoms: symptoms,
      severity: severity,
      note: note,
      reportedAt: reportedAt,
      medicalGuidance: medicalGuidance,
      reviewedByHospital: reviewedByHospital ?? this.reviewedByHospital,
    );
  }
}
