/// Kronik hastalar (Talasemi & Orak Hücre Anemisi) için genişletilmiş
/// moleküler/genotipik alt grup eşleştirme ve alloimmünizasyon modelleri.

enum ChronicConditionType {
  thalassemiaMajor('Beta Talasemi Majör (Akdeniz Anemisi)'),
  sickleCell('Orak Hücre Anemisi (SCD)');

  const ChronicConditionType(this.label);
  final String label;
}

enum AlloimmunizationRiskLevel {
  low('Düşük Risk'),
  moderate('Orta Risk'),
  high('Yüksek Risk'),
  critical('Kritik Alloimmünizasyon Riski');

  const AlloimmunizationRiskLevel(this.label);
  final String label;
}

/// Standart ABO/Rh dışındaki 5 temel klinik antijen sistemi.
class ExtendedGenotypeProfile {
  const ExtendedGenotypeProfile({
    required this.rhSubgroup,
    required this.kell,
    required this.kidd,
    required this.duffy,
    required this.mns,
  });

  /// Örn: "C+c+E-e+"
  final String rhSubgroup;

  /// Örn: "K-k+"
  final String kell;

  /// Örn: "Jk(a+b-)"
  final String kidd;

  /// Örn: "Fy(a+b-)"
  final String duffy;

  /// Örn: "M+N+S-s+"
  final String mns;

  Map<String, String> toAntigenMap() => {
        'Rh': rhSubgroup,
        'Kell': kell,
        'Kidd': kidd,
        'Duffy': duffy,
        'MNS': mns,
      };
}

class ChronicPatientGenotype {
  const ChronicPatientGenotype({
    required this.id,
    required this.maskedName,
    required this.maskedProtocolNo,
    required this.condition,
    required this.aboRh,
    required this.transfusionFrequencyDays,
    required this.lifetimeTransfusionCount,
    required this.existingAntibodies,
    required this.genotype,
  });

  final String id;
  final String maskedName;
  final String maskedProtocolNo;
  final ChronicConditionType condition;
  final String aboRh;
  final int transfusionFrequencyDays;
  final int lifetimeTransfusionCount;
  final List<String> existingAntibodies;
  final ExtendedGenotypeProfile genotype;
}

class GenotypicDonorCandidate {
  const GenotypicDonorCandidate({
    required this.donorCode,
    required this.maskedDonorName,
    required this.city,
    required this.aboRh,
    required this.genotype,
    required this.eligibleToDonate,
    required this.previousSuccessfulMatches,
  });

  final String donorCode;
  final String maskedDonorName;
  final String city;
  final String aboRh;
  final ExtendedGenotypeProfile genotype;
  final bool eligibleToDonate;
  final int previousSuccessfulMatches;
}

class GenotypicMatchResult {
  const GenotypicMatchResult({
    required this.candidate,
    required this.matchScorePercent,
    required this.matchedSystems,
    required this.mismatchedSystems,
    required this.riskLevel,
    required this.isReservedInPool,
  });

  final GenotypicDonorCandidate candidate;
  final int matchScorePercent;
  final List<String> matchedSystems;
  final List<String> mismatchedSystems;
  final AlloimmunizationRiskLevel riskLevel;
  final bool isReservedInPool;
}

class GenotypicMatchingState {
  const GenotypicMatchingState({
    required this.patients,
    required this.selectedPatientId,
    required this.reservedDonorCodesByPatient,
  });

  final List<ChronicPatientGenotype> patients;
  final String selectedPatientId;
  final Map<String, Set<String>> reservedDonorCodesByPatient;

  ChronicPatientGenotype get selectedPatient => patients.firstWhere(
        (p) => p.id == selectedPatientId,
        orElse: () => patients.first,
      );

  Set<String> get activeReservedCodes =>
      reservedDonorCodesByPatient[selectedPatient.id] ?? const {};

  GenotypicMatchingState copyWith({
    String? selectedPatientId,
    Map<String, Set<String>>? reservedDonorCodesByPatient,
  }) {
    return GenotypicMatchingState(
      patients: patients,
      selectedPatientId: selectedPatientId ?? this.selectedPatientId,
      reservedDonorCodesByPatient:
          reservedDonorCodesByPatient ?? this.reservedDonorCodesByPatient,
    );
  }
}
