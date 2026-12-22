import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../models/federated_learning_models.dart';

/// Sıfır Veri Paylaşımlı Federe Öğrenme & Differential Privacy simülasyon servisi.
class FederatedLearningService {
  const FederatedLearningService._();

  static FederatedLearningState initialState() => const FederatedLearningState(
        currentRound: 14,
        globalAccuracyPercent: 93.4,
        totalPrivacyBudgetEpsilon: 3.0,
        consumedEpsilon: 1.12,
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
          ),
        ],
      );
}

class FederatedLearningNotifier extends StateNotifier<FederatedLearningState> {
  FederatedLearningNotifier(this._ref)
      : super(FederatedLearningService.initialState());

  final Ref _ref;

  /// Yeni Federe Öğrenme turunu (round) simüle eder; yalnızca anonim model
  /// ağırlıkları toplanır, ham hasta verisi kesinlikle dışarı çıkmaz.
  void runNextRound() {
    final nextRound = state.currentRound + 1;
    final nextConsumed =
        (state.consumedEpsilon + 0.08).clamp(0.0, state.totalPrivacyBudgetEpsilon);
    final updatedNodes = state.nodes.map((node) {
      final improved = (node.localAccuracyPercent + 0.35).clamp(80.0, 99.2);
      final nodeEps = (node.epsilonSpent + 0.07)
          .clamp(0.0, state.totalPrivacyBudgetEpsilon);
      return node.copyWith(
        localAccuracyPercent: double.parse(improved.toStringAsFixed(1)),
        epsilonSpent: double.parse(nodeEps.toStringAsFixed(2)),
        status: FederatedNodeStatus.synced,
      );
    }).toList();

    final avgAcc = updatedNodes.fold<double>(
          0.0,
          (sum, n) => sum + n.localAccuracyPercent,
        ) /
        updatedNodes.length;

    state = FederatedLearningState(
      currentRound: nextRound,
      globalAccuracyPercent: double.parse(avgAcc.toStringAsFixed(1)),
      totalPrivacyBudgetEpsilon: state.totalPrivacyBudgetEpsilon,
      consumedEpsilon: double.parse(nextConsumed.toStringAsFixed(2)),
      nodes: updatedNodes,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.federatedRoundExecuted,
          actorName: 'Federe AI Koordinatörü',
          actorRole: 'ministry',
          targetId: 'fl-round-$nextRound',
          detail:
              'Tur #$nextRound tamamlandı • Küresel Doğruluk %${state.globalAccuracyPercent} • ε=${state.consumedEpsilon}/${state.totalPrivacyBudgetEpsilon} • Ham PII: 0',
        );
  }
}

final federatedLearningProvider =
    StateNotifierProvider<FederatedLearningNotifier, FederatedLearningState>(
        (ref) {
  return FederatedLearningNotifier(ref);
});
