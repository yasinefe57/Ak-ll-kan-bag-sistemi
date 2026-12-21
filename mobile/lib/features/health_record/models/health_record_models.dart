class VitalMeasurement {
  const VitalMeasurement({
    required this.label,
    required this.value,
    required this.unit,
    required this.referenceRange,
    required this.isNormal,
    required this.measuredAt,
  });

  final String label;
  final String value;
  final String unit;
  final String referenceRange;
  final bool isNormal;
  final DateTime measuredAt;
}

class SerologyTestItem {
  const SerologyTestItem({
    required this.testName,
    required this.result,
    required this.isSafe,
    required this.testedAt,
  });

  final String testName;
  final String result;
  final bool isSafe;
  final DateTime testedAt;
}

/// Acil Durum Sağlık Kartı (ICE — In Case of Emergency).
class EmergencyHealthCard {
  const EmergencyHealthCard({
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
    this.allergies = 'Bilinen alerji yok',
    this.regularMedications = 'Düzenli ilaç kullanımı yok',
    this.medicalNotes = '',
  });

  final String emergencyContactName;
  final String emergencyContactPhone;
  final String allergies;
  final String regularMedications;
  final String medicalNotes;

  bool get hasContact =>
      emergencyContactName.trim().isNotEmpty &&
      emergencyContactPhone.trim().isNotEmpty;

  EmergencyHealthCard copyWith({
    String? emergencyContactName,
    String? emergencyContactPhone,
    String? allergies,
    String? regularMedications,
    String? medicalNotes,
  }) {
    return EmergencyHealthCard(
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone:
          emergencyContactPhone ?? this.emergencyContactPhone,
      allergies: allergies ?? this.allergies,
      regularMedications: regularMedications ?? this.regularMedications,
      medicalNotes: medicalNotes ?? this.medicalNotes,
    );
  }
}
