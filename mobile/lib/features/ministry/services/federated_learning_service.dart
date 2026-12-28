import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../models/federated_learning_models.dart';

/// Sıfır Veri Paylaşımlı Federe Öğrenme & Differential Privacy simülasyon servisi.
class FederatedLearningService {
  const FederatedLearningService._();

  static const List<String> trainingStages = [
    'Yerel Hastane Sunucularında Eğitim (PII Dışarı Çıkmaz)',
    'Anonim Ağırlık + Differential Privacy Aktarımı',
    'Ulusal Federe Toplayıcıda Küresel Birleştirme',
  ];

  static FederatedLearningState initialState() => const FederatedLearningState(
        currentRound: 14,
        globalAccuracyPercent: 93.4,
        totalPrivacyBudgetEpsilon: 3.0,
        consumedEpsilon: 1.12,
        accuracyHistory: [
          FederatedAccuracyPoint(round: 1, accuracyPercent: 78.4),
          FederatedAccuracyPoint(round: 3, accuracyPercent: 82.6),
          FederatedAccuracyPoint(round: 6, accuracyPercent: 86.2),
          FederatedAccuracyPoint(round: 9, accuracyPercent: 89.5),
          FederatedAccuracyPoint(round: 12, accuracyPercent: 92.1),
          FederatedAccuracyPoint(round: 14, accuracyPercent: 93.4),
        ],
        nodes: [
          FederatedHospitalNode(
            id: 'fl-ank-bilkent',
            hospitalName: 'Ankara Bilkent Şehir Hst.',
            city: 'Ankara',
            localDatasetSize: 18420,
            localAccuracyPercent: 94.1,
            weightPayloadKb: 412,
            epsilonSpent: 1.08,
            status: FederatedNodeStatus.synced,
            rawPiiExposed: false,
            includedInRound: true,
          ),
          FederatedHospitalNode(
            id: 'fl-ist-sakura',
            hospitalName: 'Başakşehir Çam ve Sakura',
            city: 'İstanbul',
            localDatasetSize: 24150,
            localAccuracyPercent: 94.6,
            weightPayloadKb: 428,
            epsilonSpent: 1.15,
            status: FederatedNodeStatus.synced,
            rawPiiExposed: false,
            includedInRound: true,
          ),
          FederatedHospitalNode(
            id: 'fl-izm-ege',
            hospitalName: 'Ege Üniversitesi Tıp Fak.',
            city: 'İzmir',
            localDatasetSize: 12890,
            localAccuracyPercent: 92.8,
            weightPayloadKb: 396,
            epsilonSpent: 1.04,
            status: FederatedNodeStatus.synced,
            rawPiiExposed: false,
            includedInRound: true,
          ),
          FederatedHospitalNode(
            id: 'fl-ada-sehir',
            hospitalName: 'Adana Şehir Eğitim Hst.',
            city: 'Adana',
            localDatasetSize: 10340,
            localAccuracyPercent: 92.1,
            weightPayloadKb: 388,
            epsilonSpent: 1.19,
            status: FederatedNodeStatus.synced,
            rawPiiExposed: false,
            includedInRound: true,
          ),
        ],
      );
}

class FederatedLearningNotifier extends StateNotifier<FederatedLearningState> {
  FederatedLearningNotifier(this._ref)
      : super(FederatedLearningService.initialState());

  final Ref _ref;

  /// Belirli bir hastane düğümünü sonraki eğitim turlarına dahil eder / hariç tutar.
  void toggleNodeInclusion(String nodeId, bool included) {
    if (state.isTrainingRound) return;
    final updatedNodes = state.nodes.map((node) {
      if (node.id != nodeId) return node;
      return node.copyWith(
        includedInRound: included,
        status:
            included ? FederatedNodeStatus.synced : FederatedNodeStatus.idle,
      );
    }).toList();

    state = state.copyWith(nodes: updatedNodes);
  }

  /// 3 aşamalı canlı ilerleme animasyonu ile yeni Federe Öğrenme turunu çalıştırır.
  Future<bool> runAnimatedTrainingRound({
    Duration stageDelay = const Duration(milliseconds: 550),
  }) async {
    if (state.isTrainingRound || state.includedNodeCount == 0) {
      return false;
    }

    // Aşama 1: Yerel Hastane Sunucularında Eğitim
    state = state.copyWith(
      isTrainingRound: true,
      trainingStageIndex: 1,
      trainingStageLabel: FederatedLearningService.trainingStages[0],
      nodes: state.nodes
          .map(
            (n) => n.copyWith(
              status: n.includedInRound
                  ? FederatedNodeStatus.training
                  : FederatedNodeStatus.idle,
            ),
          )
          .toList(),
    );
    await Future<void>.delayed(stageDelay);
    if (!mounted) return false;

    // Aşama 2: Anonim Ağırlık + Differential Privacy Aktarımı
    state = state.copyWith(
      trainingStageIndex: 2,
      trainingStageLabel: FederatedLearningService.trainingStages[1],
    );
    await Future<void>.delayed(stageDelay);
    if (!mounted) return false;

    // Aşama 3: Ulusal Federe Toplayıcıda Küresel Birleştirme
    state = state.copyWith(
      trainingStageIndex: 3,
      trainingStageLabel: FederatedLearningService.trainingStages[2],
    );
    await Future<void>.delayed(stageDelay);
    if (!mounted) return false;

    runNextRound();
    return true;
  }

  /// Yeni Federe Öğrenme turunu (round) tamamlar; yalnızca `includedInRound == true`
  /// olan hastanelerin anonim model ağırlıkları küresel birleştirmeye katılır.
  void runNextRound() {
    final activeNodes = state.nodes.where((n) => n.includedInRound).toList();
    if (activeNodes.isEmpty) {
      state = state.copyWith(
        isTrainingRound: false,
        trainingStageIndex: 0,
        clearStageLabel: true,
      );
      return;
    }

    final nextRound = state.currentRound + 1;
    final nextConsumed = (state.consumedEpsilon + 0.08)
        .clamp(0.0, state.totalPrivacyBudgetEpsilon);

    final updatedNodes = state.nodes.map((node) {
      if (!node.includedInRound) {
        return node.copyWith(status: FederatedNodeStatus.idle);
      }
      final improved = (node.localAccuracyPercent + 0.35).clamp(80.0, 99.2);
      final nodeEps = (node.epsilonSpent + 0.07)
          .clamp(0.0, state.totalPrivacyBudgetEpsilon);
      return node.copyWith(
        localAccuracyPercent: double.parse(improved.toStringAsFixed(1)),
        epsilonSpent: double.parse(nodeEps.toStringAsFixed(2)),
        status: FederatedNodeStatus.synced,
      );
    }).toList();

    final includedUpdated =
        updatedNodes.where((n) => n.includedInRound).toList();
    final avgAcc = includedUpdated.fold<double>(
          0.0,
          (sum, n) => sum + n.localAccuracyPercent,
        ) /
        includedUpdated.length;
    final roundedGlobalAcc = double.parse(avgAcc.toStringAsFixed(1));

    final updatedHistory = [
      ...state.accuracyHistory,
      FederatedAccuracyPoint(
        round: nextRound,
        accuracyPercent: roundedGlobalAcc,
      ),
    ];

    state = FederatedLearningState(
      currentRound: nextRound,
      globalAccuracyPercent: roundedGlobalAcc,
      totalPrivacyBudgetEpsilon: state.totalPrivacyBudgetEpsilon,
      consumedEpsilon: double.parse(nextConsumed.toStringAsFixed(2)),
      nodes: updatedNodes,
      accuracyHistory: updatedHistory,
      isTrainingRound: false,
      trainingStageIndex: 0,
      trainingStageLabel: null,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.federatedRoundExecuted,
          actorName: 'Federe AI Koordinatörü',
          actorRole: 'ministry',
          targetId: 'fl-round-$nextRound',
          detail:
              'Tur #$nextRound tamamlandı (${includedUpdated.length}/${updatedNodes.length} hastane) • Küresel Doğruluk %${state.globalAccuracyPercent} • ε=${state.consumedEpsilon}/${state.totalPrivacyBudgetEpsilon} • Ham PII: 0',
        );
  }
}

final federatedLearningProvider =
    StateNotifierProvider<FederatedLearningNotifier, FederatedLearningState>(
        (ref) {
  return FederatedLearningNotifier(ref);
});
