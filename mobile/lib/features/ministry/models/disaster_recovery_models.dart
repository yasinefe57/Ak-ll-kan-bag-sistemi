/// Faz V2-14: Aktif-Aktif Veri Merkezi İş Sürekliliği ve Felaket Kurtarma (DR) Modelleri.

enum DataCenterRole {
  primary('Aktif Birincil'),
  secondary('Aktif İkincil (Yedek)');

  const DataCenterRole(this.label);
  final String label;
}

enum DataCenterHealth {
  healthy('Sağlıklı'),
  degraded('Gecikmeli'),
  failoverActive('Failover Devrede');

  const DataCenterHealth(this.label);
  final String label;
}

class DataCenterNode {
  const DataCenterNode({
    required this.id,
    required this.name,
    required this.city,
    required this.role,
    required this.health,
    required this.replicationSyncPercent,
    required this.latencyMs,
    required this.activeConnections,
  });

  final String id;
  final String name;
  final String city;
  final DataCenterRole role;
  final DataCenterHealth health;
  final double replicationSyncPercent;
  final int latencyMs;
  final int activeConnections;

  DataCenterNode copyWith({
    DataCenterRole? role,
    DataCenterHealth? health,
    double? replicationSyncPercent,
    int? latencyMs,
    int? activeConnections,
  }) {
    return DataCenterNode(
      id: id,
      name: name,
      city: city,
      role: role ?? this.role,
      health: health ?? this.health,
      replicationSyncPercent:
          replicationSyncPercent ?? this.replicationSyncPercent,
      latencyMs: latencyMs ?? this.latencyMs,
      activeConnections: activeConnections ?? this.activeConnections,
    );
  }
}

class FailoverDrillRecord {
  const FailoverDrillRecord({
    required this.id,
    required this.timestamp,
    required this.initiatedByMasked,
    required this.fromCenterName,
    required this.toCenterName,
    required this.measuredRtoSeconds,
    required this.rpoDataLossSeconds,
    required this.dataConsistencyVerified,
    required this.summary,
  });

  final String id;
  final DateTime timestamp;
  final String initiatedByMasked;
  final String fromCenterName;
  final String toCenterName;
  final int measuredRtoSeconds;
  final int rpoDataLossSeconds;
  final bool dataConsistencyVerified;
  final String summary;
}

class DisasterRecoveryState {
  const DisasterRecoveryState({
    required this.nodes,
    required this.rpoTargetSeconds,
    required this.currentRpoSeconds,
    required this.rtoTargetSeconds,
    required this.currentRtoSeconds,
    required this.drillHistory,
  });

  final List<DataCenterNode> nodes;
  final int rpoTargetSeconds;
  final int currentRpoSeconds;
  final int rtoTargetSeconds;
  final int currentRtoSeconds;
  final List<FailoverDrillRecord> drillHistory;

  bool get isRpoWithinSla => currentRpoSeconds <= rpoTargetSeconds;
  bool get isRtoWithinSla => currentRtoSeconds <= rtoTargetSeconds;

  double get averageSyncPercent {
    if (nodes.isEmpty) return 0;
    return nodes.fold<double>(0, (s, n) => s + n.replicationSyncPercent) /
        nodes.length;
  }

  DataCenterNode get activePrimary => nodes.firstWhere(
        (n) => n.role == DataCenterRole.primary,
        orElse: () => nodes.first,
      );

  DisasterRecoveryState copyWith({
    List<DataCenterNode>? nodes,
    int? currentRpoSeconds,
    int? currentRtoSeconds,
    List<FailoverDrillRecord>? drillHistory,
  }) {
    return DisasterRecoveryState(
      nodes: nodes ?? this.nodes,
      rpoTargetSeconds: rpoTargetSeconds,
      currentRpoSeconds: currentRpoSeconds ?? this.currentRpoSeconds,
      rtoTargetSeconds: rtoTargetSeconds,
      currentRtoSeconds: currentRtoSeconds ?? this.currentRtoSeconds,
      drillHistory: drillHistory ?? this.drillHistory,
    );
  }
}
