enum IntegrationStatus {
  online('Çevrimiçi'),
  degraded('Yavaşlama'),
  outage('Kesinti');

  const IntegrationStatus(this.label);

  final String label;
}

class SystemIntegrationHealth {
  const SystemIntegrationHealth({
    required this.id,
    required this.serviceName,
    required this.endpointLabel,
    required this.status,
    required this.latencyMs,
    required this.uptimePercent,
    required this.lastCheckedAt,
  });

  final String id;
  final String serviceName;
  final String endpointLabel;
  final IntegrationStatus status;
  final int latencyMs;
  final double uptimePercent;
  final DateTime lastCheckedAt;

  SystemIntegrationHealth copyWith({
    IntegrationStatus? status,
    int? latencyMs,
    double? uptimePercent,
    DateTime? lastCheckedAt,
  }) {
    return SystemIntegrationHealth(
      id: id,
      serviceName: serviceName,
      endpointLabel: endpointLabel,
      status: status ?? this.status,
      latencyMs: latencyMs ?? this.latencyMs,
      uptimePercent: uptimePercent ?? this.uptimePercent,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    );
  }
}
