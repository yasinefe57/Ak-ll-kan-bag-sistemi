/// Sıfır Veri Paylaşımlı Federe Öğrenme (Federated Learning) & Differential Privacy modelleri.

enum FederatedNodeStatus {
  synced('Ağırlık İletildi'),
  training('Yerel Eğitimde'),
  idle('Beklemede');

  const FederatedNodeStatus(this.label);
  final String label;
}

class FederatedHospitalNode {
  const FederatedHospitalNode({
    required this.id,
    required this.hospitalName,
    required this.city,
    required this.localDatasetSize,
    required this.localAccuracyPercent,
    required this.weightPayloadKb,
    required this.epsilonSpent,
    required this.status,
    required this.rawPiiExposed,
  });

  final String id;
  final String hospitalName;
  final String city;
  final int localDatasetSize;
  final double localAccuracyPercent;
  final int weightPayloadKb;
  final double epsilonSpent;
  final FederatedNodeStatus status;

  /// KVKK & Sıfır Veri Paylaşımı garantisi: Her zaman false olmalıdır.
  final bool rawPiiExposed;

  FederatedHospitalNode copyWith({
    double? localAccuracyPercent,
    double? epsilonSpent,
    FederatedNodeStatus? status,
  }) {
    return FederatedHospitalNode(
      id: id,
      hospitalName: hospitalName,
      city: city,
      localDatasetSize: localDatasetSize,
      localAccuracyPercent: localAccuracyPercent ?? this.localAccuracyPercent,
      weightPayloadKb: weightPayloadKb,
      epsilonSpent: epsilonSpent ?? this.epsilonSpent,
      status: status ?? this.status,
      rawPiiExposed: rawPiiExposed,
    );
  }
}

class FederatedLearningState {
  const FederatedLearningState({
    required this.currentRound,
    required this.globalAccuracyPercent,
    required this.totalPrivacyBudgetEpsilon,
    required this.consumedEpsilon,
    required this.nodes,
  });

  final int currentRound;
  final double globalAccuracyPercent;
  final double totalPrivacyBudgetEpsilon;
  final double consumedEpsilon;
  final List<FederatedHospitalNode> nodes;

  double get remainingEpsilon {
    final rem = totalPrivacyBudgetEpsilon - consumedEpsilon;
    return rem < 0 ? 0 : rem;
  }

  double get privacyUsageRatio =>
      (consumedEpsilon / totalPrivacyBudgetEpsilon).clamp(0.0, 1.0);

  bool get zeroRawDataShared => nodes.every((n) => !n.rawPiiExposed);

  int get totalLocalRecords =>
      nodes.fold<int>(0, (sum, n) => sum + n.localDatasetSize);
}
