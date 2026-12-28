import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/disaster_recovery_models.dart';

/// Faz V2-14+: Afet & Kriz Anı Operasyon Sürekliliği ve Aktif-Aktif Failover Tatbikat Servisi.
class DisasterRecoveryNotifier extends StateNotifier<DisasterRecoveryState> {
  DisasterRecoveryNotifier(this._ref) : super(_initialState());

  final Ref _ref;
  int _logSeq = 0;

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
      continuityLogs: [],
    );
  }

  ContinuityLogEntry _newLog({
    required String title,
    required String detail,
    bool isOperationalImpact = false,
    bool isRecovery = false,
  }) {
    _logSeq++;
    final now = DateTime.now();
    return ContinuityLogEntry(
      id: 'dr-log-${now.microsecondsSinceEpoch}-$_logSeq',
      timestamp: now,
      title: title,
      detail: detail,
      isOperationalImpact: isOperationalImpact,
      isRecovery: isRecovery,
    );
  }

  static const List<String> _operationalImpactSteps = [
    'Etkilenen bölgedeki hastaneler otomatik Offline/Lite moda geçirildi',
    'Aktif kan sevkiyat rotaları yedek bölge kan merkezlerine yönlendirildi',
    'Acil çağrı kuyruğu yedek sunucuda senkronize edildi',
  ];

  /// Senkron Failover tatbikatı (unit test uyumluluğu + anlık tetikleme).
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
    const measuredRto = 12;
    const measuredRpo = 0;
    final totalConnections =
        currentPrimary.activeConnections + currentSecondary.activeConnections;

    final updatedNodes = state.nodes.map((node) {
      if (node.id == currentPrimary.id) {
        return node.copyWith(
          role: DataCenterRole.secondary,
          health: DataCenterHealth.offline,
          latencyMs: 0,
          activeConnections: 0,
        );
      }
      if (node.id == currentSecondary.id) {
        return node.copyWith(
          role: DataCenterRole.primary,
          health: DataCenterHealth.failoverActive,
          replicationSyncPercent: 100.0,
          latencyMs: 10,
          activeConnections: totalConnections,
        );
      }
      return node;
    }).toList();

    final newLogs = <ContinuityLogEntry>[
      _newLog(
        title: 'Acil Çağrı Kuyruğu Senkronize Edildi',
        detail: _operationalImpactSteps[2],
        isOperationalImpact: true,
      ),
      _newLog(
        title: 'Kan Sevkiyat Rotaları Yeniden Yönlendirildi',
        detail: _operationalImpactSteps[1],
        isOperationalImpact: true,
      ),
      _newLog(
        title: 'Hastaneler Offline / Lite Moda Geçirildi',
        detail: _operationalImpactSteps[0],
        isOperationalImpact: true,
      ),
      _newLog(
        title: 'Veri Merkezi Failover Geçişi Tamamlandı',
        detail:
            '${currentPrimary.name} devre dışı simüle edildi; trafik ${currentSecondary.name} üzerine aktarıldı (RTO: $measuredRto sn, RPO: $measuredRpo sn).',
      ),
    ];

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
          '${currentPrimary.city} → ${currentSecondary.city} afet geçişi $measuredRto sn içinde tamamlandı; %100 veri tutarlılığı ve kan operasyonu sürekliliği doğrulandı.',
      operationalSteps: _operationalImpactSteps,
    );

    state = state.copyWith(
      nodes: updatedNodes,
      currentRpoSeconds: measuredRpo,
      currentRtoSeconds: measuredRto,
      drillHistory: [record, ...state.drillHistory],
      continuityLogs: [...newLogs, ...state.continuityLogs],
      isDrillRunning: false,
      isFailoverMode: true,
      currentStepIndex: 4,
      clearStepLabel: true,
      hospitalsInLiteFallback: true,
      shipmentsRerouted: true,
      emergencyQueueSynced: true,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.drFailoverDrillExecuted,
          actorName: actorName,
          actorRole: actorRole,
          targetId: '${currentPrimary.id}->${currentSecondary.id}',
          detail:
              'Afet Failover tatbikatı tamamlandı: RTO $measuredRto sn (Hedef <= ${state.rtoTargetSeconds} sn), RPO $measuredRpo sn, Veri Tutarlılığı: %100.',
          timestamp: now,
        );

    return record;
  }

  /// Adım adım canlı Afet & Kriz Anı Failover tatbikatı yürütür.
  Future<FailoverDrillRecord?> startStepByStepFailoverDrill({
    required String actorName,
    required String actorRole,
    Duration stepDelay = const Duration(milliseconds: 550),
  }) async {
    if (actorRole != 'ministry' || state.isDrillRunning) {
      return null;
    }

    final dc01 = state.nodes.firstWhere(
      (n) => n.id == 'dc-ankara',
      orElse: () => state.nodes.first,
    );
    final dc02 = state.nodes.firstWhere(
      (n) => n.id == 'dc-istanbul-izmir',
      orElse: () => state.nodes.last,
    );
    final totalConn = dc01.activeConnections + dc02.activeConnections;

    // Adım 1: Ankara Ana Veri Merkezi (DC-01) devre dışı, trafik DC-02'ye aktarılıyor
    state = state.copyWith(
      isDrillRunning: true,
      currentStepIndex: 1,
      currentStepLabel:
          'Adım 1/4: Ankara Ana Veri Merkezi (DC-01) devre dışı simüle ediliyor, trafik DC-02\'ye aktarılıyor...',
      currentRpoSeconds: 1,
      currentRtoSeconds: 18,
      nodes: state.nodes.map((n) {
        if (n.id == dc01.id) {
          return n.copyWith(
            role: DataCenterRole.secondary,
            health: DataCenterHealth.offline,
            latencyMs: 0,
            activeConnections: 0,
          );
        }
        if (n.id == dc02.id) {
          return n.copyWith(
            role: DataCenterRole.primary,
            health: DataCenterHealth.failoverActive,
            replicationSyncPercent: 100.0,
            latencyMs: 12,
            activeConnections: totalConn,
          );
        }
        return n;
      }).toList(),
      continuityLogs: [
        _newLog(
          title: 'Adım 1: DC-01 Devre Dışı → DC-02 Aktif Birincil',
          detail:
              '${dc01.name} devre dışı simüle edildi; $totalConn aktif oturum ${dc02.name} üzerine kesintisiz aktarıldı.',
        ),
        ...state.continuityLogs,
      ],
    );

    await Future<void>.delayed(stepDelay);
    if (!mounted) return null;

    // Adım 2: Hastaneler Offline/Lite moda geçirildi
    state = state.copyWith(
      currentStepIndex: 2,
      currentStepLabel: 'Adım 2/4: ${_operationalImpactSteps[0]}...',
      currentRpoSeconds: 0,
      currentRtoSeconds: 14,
      hospitalsInLiteFallback: true,
      continuityLogs: [
        _newLog(
          title: 'Adım 2: Hastane Operasyon Koruması',
          detail: _operationalImpactSteps[0],
          isOperationalImpact: true,
        ),
        ...state.continuityLogs,
      ],
    );

    await Future<void>.delayed(stepDelay);
    if (!mounted) return null;

    // Adım 3: Kan sevkiyat rotaları yedek BKM'lere yönlendirildi
    state = state.copyWith(
      currentStepIndex: 3,
      currentStepLabel: 'Adım 3/4: ${_operationalImpactSteps[1]}...',
      currentRtoSeconds: 12,
      shipmentsRerouted: true,
      continuityLogs: [
        _newLog(
          title: 'Adım 3: Soğuk Zincir Lojistik Yönlendirmesi',
          detail: _operationalImpactSteps[1],
          isOperationalImpact: true,
        ),
        ...state.continuityLogs,
      ],
    );

    await Future<void>.delayed(stepDelay);
    if (!mounted) return null;

    // Adım 4: Acil çağrı kuyruğu yedek sunucuda senkronize edildi + tatbikat kaydı
    final now = DateTime.now();
    const measuredRto = 12;
    const measuredRpo = 0;
    final maskedActor = PrivacyMasker.maskName(actorName);

    final record = FailoverDrillRecord(
      id: 'dr-${now.microsecondsSinceEpoch}-${state.drillHistory.length + 1}',
      timestamp: now,
      initiatedByMasked: maskedActor,
      fromCenterName: dc01.name,
      toCenterName: dc02.name,
      measuredRtoSeconds: measuredRto,
      rpoDataLossSeconds: measuredRpo,
      dataConsistencyVerified: true,
      summary:
          '${dc01.city} → ${dc02.city} afet geçişi $measuredRto sn RTO / $measuredRpo sn RPO ile tamamlandı. Tüm kan operasyonu adımları doğrulandı.',
      operationalSteps: _operationalImpactSteps,
    );

    state = state.copyWith(
      isDrillRunning: false,
      isFailoverMode: true,
      currentStepIndex: 4,
      clearStepLabel: true,
      currentRpoSeconds: measuredRpo,
      currentRtoSeconds: measuredRto,
      emergencyQueueSynced: true,
      nodes: state.nodes.map((n) {
        if (n.id == dc02.id) {
          return n.copyWith(latencyMs: 10, replicationSyncPercent: 100.0);
        }
        return n;
      }).toList(),
      drillHistory: [record, ...state.drillHistory],
      continuityLogs: [
        _newLog(
          title: 'Adım 4: Acil Çağrı Kuyruğu Senkronizasyonu Tamamlandı',
          detail: _operationalImpactSteps[2],
          isOperationalImpact: true,
        ),
        ...state.continuityLogs,
      ],
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.drFailoverDrillExecuted,
          actorName: actorName,
          actorRole: actorRole,
          targetId: '${dc01.id}->${dc02.id}',
          detail:
              'Afet & Kriz Anı Failover tatbikatı tamamlandı: RTO $measuredRto sn, RPO $measuredRpo sn, Veri Tutarlılığı %100.',
          timestamp: now,
        );

    return record;
  }

  /// Tatbikat sonrası Ankara DC-01'i tekrar birincil moda alıp normal operasyona döner.
  void restoreNormalOperation({
    required String actorName,
    required String actorRole,
  }) {
    if (actorRole != 'ministry' || state.isDrillRunning) return;

    final now = DateTime.now();
    final restoredNodes = state.nodes.map((node) {
      if (node.id == 'dc-ankara') {
        return node.copyWith(
          role: DataCenterRole.primary,
          health: DataCenterHealth.healthy,
          replicationSyncPercent: 99.98,
          latencyMs: 11,
          activeConnections: 1842,
        );
      }
      if (node.id == 'dc-istanbul-izmir') {
        return node.copyWith(
          role: DataCenterRole.secondary,
          health: DataCenterHealth.healthy,
          replicationSyncPercent: 99.98,
          latencyMs: 14,
          activeConnections: 1410,
        );
      }
      return node;
    }).toList();

    state = state.copyWith(
      nodes: restoredNodes,
      currentRpoSeconds: 2,
      currentRtoSeconds: 14,
      isFailoverMode: false,
      isDrillRunning: false,
      currentStepIndex: 0,
      clearStepLabel: true,
      hospitalsInLiteFallback: false,
      shipmentsRerouted: false,
      emergencyQueueSynced: false,
      continuityLogs: [
        _newLog(
          title: 'Normal Operasyona Dönüldü (Failback)',
          detail:
              'Ankara Ana Veri Merkezi (DC-01) yeniden Aktif Birincil moda alındı. Hastaneler standart bağlantı moduna, sevkiyat rotaları normal planına döndü.',
          isRecovery: true,
        ),
        ...state.continuityLogs,
      ],
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.drFailoverDrillExecuted,
          actorName: actorName,
          actorRole: actorRole,
          targetId: 'dc-istanbul-izmir->dc-ankara',
          detail:
              'Normal operasyona dönüldü (Failback): DC-01 birincil, tüm operasyon akışı normal.',
          timestamp: now,
        );
  }
}

final disasterRecoveryProvider =
    StateNotifierProvider<DisasterRecoveryNotifier, DisasterRecoveryState>(
        (ref) {
  return DisasterRecoveryNotifier(ref);
});
