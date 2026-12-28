/// Sıfır Veri Paylaşımlı Federe Öğrenme (Federated Learning) & Differential Privacy modelleri.

enum FederatedNodeStatus {
  synced('Ağırlık İletildi'),
  training('Yerel Eğitimde'),
  idle('Beklemede (Hariç)');

  const FederatedNodeStatus(this.label);
  final String label;
}

class FederatedAccuracyPoint {
  const FederatedAccuracyPoint({
    required this.round,
    required this.accuracyPercent,
  });

  final int round;
  final double accuracyPercent;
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
    this.includedInRound = true,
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

  /// Hastane düğümünün bir sonraki eğitim turuna dahil edilip edilmeyeceği.
  final bool includedInRound;

  FederatedHospitalNode copyWith({
    double? localAccuracyPercent,
    double? epsilonSpent,
    FederatedNodeStatus? status,
    bool? includedInRound,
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
      includedInRound: includedInRound ?? this.includedInRound,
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
    this.accuracyHistory = const [],
    this.isTrainingRound = false,
    this.trainingStageIndex = 0,
    this.trainingStageLabel,
  });

  final int currentRound;
  final double globalAccuracyPercent;
  final double totalPrivacyBudgetEpsilon;
  final double consumedEpsilon;
  final List<FederatedHospitalNode> nodes;
  final List<FederatedAccuracyPoint> accuracyHistory;
  final bool isTrainingRound;
  final int trainingStageIndex;
  final String? trainingStageLabel;

  double get remainingEpsilon {
    final rem = totalPrivacyBudgetEpsilon - consumedEpsilon;
    return rem < 0 ? 0 : rem;
  }

  double get privacyUsageRatio =>
      (consumedEpsilon / totalPrivacyBudgetEpsilon).clamp(0.0, 1.0);

  bool get zeroRawDataShared => nodes.every((n) => !n.rawPiiExposed);

  int get includedNodeCount => nodes.where((n) => n.includedInRound).length;

  int get totalLocalRecords => nodes
      .where((n) => n.includedInRound)
      .fold<int>(0, (sum, n) => sum + n.localDatasetSize);

  FederatedLearningState copyWith({
    int? currentRound,
    double? globalAccuracyPercent,
    double? consumedEpsilon,
    List<FederatedHospitalNode>? nodes,
    List<FederatedAccuracyPoint>? accuracyHistory,
    bool? isTrainingRound,
    int? trainingStageIndex,
    String? trainingStageLabel,
    bool clearStageLabel = false,
  }) {
    return FederatedLearningState(
      currentRound: currentRound ?? this.currentRound,
      globalAccuracyPercent:
          globalAccuracyPercent ?? this.globalAccuracyPercent,
      totalPrivacyBudgetEpsilon: totalPrivacyBudgetEpsilon,
      consumedEpsilon: consumedEpsilon ?? this.consumedEpsilon,
      nodes: nodes ?? this.nodes,
      accuracyHistory: accuracyHistory ?? this.accuracyHistory,
      isTrainingRound: isTrainingRound ?? this.isTrainingRound,
      trainingStageIndex: trainingStageIndex ?? this.trainingStageIndex,
      trainingStageLabel: clearStageLabel
          ? null
          : (trainingStageLabel ?? this.trainingStageLabel),
    );
  }
}
