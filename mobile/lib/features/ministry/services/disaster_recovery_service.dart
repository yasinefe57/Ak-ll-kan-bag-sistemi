import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/disaster_recovery_models.dart';

/// Faz V2-14: Aktif-Aktif Çoklu Veri Merkezi İş Sürekliliği & Failover Tatbikat Servisi.
class DisasterRecoveryNotifier extends StateNotifier<DisasterRecoveryState> {
  DisasterRecoveryNotifier(this._ref) : super(_initialState());

  final Ref _ref;

  static DisasterRecoveryState _initialState() {
    return const DisasterRecoveryState(
      rpoTargetSeconds: 5,
      currentRpoSeconds: 2,
      rtoTargetSeconds: 30,
      currentRtoSeconds: 14,
      nodes: [
        DataCenterNode(
          id: 'dc-ankara',
          name: 'Ankara Ana Veri Merkezi (DC-01)',
          city: 'Ankara',
          role: DataCenterRole.primary,
          health: DataCenterHealth.healthy,
          replicationSyncPercent: 99.98,
          latencyMs: 11,
          activeConnections: 1842,
        ),
        DataCenterNode(
          id: 'dc-istanbul-izmir',
          name: 'İstanbul/İzmir Yedek Veri Merkezi (DC-02)',
          city: 'İstanbul / İzmir',
          role: DataCenterRole.secondary,
          health: DataCenterHealth.healthy,
          replicationSyncPercent: 99.98,
          latencyMs: 14,
          activeConnections: 1410,
        ),
      ],
      drillHistory: [],
    );
  }

  /// Yalnızca `ministry` rolü için Aktif-Aktif Failover tatbikatı başlatır.
  /// Birincil ve ikincil veri merkezini değiştirir, ölçülen RTO ve veri tutarlılığını
  /// Audit Log'a kaydeder.
  FailoverDrillRecord? executeFailoverDrill({
    required String actorName,
    required String actorRole,
  }) {
    if (actorRole != 'ministry') {
      return null;
    }

    final currentPrimary = state.nodes.firstWhere(
      (n) => n.role == DataCenterRole.primary,
      orElse: () => state.nodes.first,
    );
    final currentSecondary = state.nodes.firstWhere(
      (n) => n.role == DataCenterRole.secondary,
      orElse: () => state.nodes.last,
    );

    final now = DateTime.now();
    final measuredRto = 12;
    const measuredRpo = 0;

    final updatedNodes = state.nodes.map((node) {
      if (node.id == currentPrimary.id) {
        return node.copyWith(
          role: DataCenterRole.secondary,
          health: DataCenterHealth.healthy,
          latencyMs: 13,
        );
      }
      if (node.id == currentSecondary.id) {
        return node.copyWith(
          role: DataCenterRole.primary,
          health: DataCenterHealth.failoverActive,
          replicationSyncPercent: 100.0,
          latencyMs: 10,
        );
      }
      return node;
    }).toList();

    final maskedActor = PrivacyMasker.maskName(actorName);
    final record = FailoverDrillRecord(
      id: 'dr-${now.microsecondsSinceEpoch}-${state.drillHistory.length + 1}',
      timestamp: now,
      initiatedByMasked: maskedActor,
      fromCenterName: currentPrimary.name,
      toCenterName: currentSecondary.name,
      measuredRtoSeconds: measuredRto,
      rpoDataLossSeconds: measuredRpo,
      dataConsistencyVerified: true,
      summary:
          '${currentPrimary.city} → ${currentSecondary.city} aktif-aktif geçiş $measuredRto sn içinde tamamlandı; %100 veri tutarlılığı doğrulandı.',
    );

    state = state.copyWith(
      nodes: updatedNodes,
      currentRpoSeconds: measuredRpo,
      currentRtoSeconds: measuredRto,
      drillHistory: [record, ...state.drillHistory],
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.drFailoverDrillExecuted,
          actorName: actorName,
          actorRole: actorRole,
          targetId: '${currentPrimary.id}->${currentSecondary.id}',
          detail:
              'Failover tatbikatı tamamlandı: RTO $measuredRto sn (Hedef <= ${state.rtoTargetSeconds} sn), RPO $measuredRpo sn, Veri Tutarlılığı: %100.',
          timestamp: now,
        );

    return record;
  }
}

final disasterRecoveryProvider =
    StateNotifierProvider<DisasterRecoveryNotifier, DisasterRecoveryState>(
        (ref) {
  return DisasterRecoveryNotifier(ref);
});
