import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/system_health_models.dart';

class SystemHealthNotifier extends StateNotifier<List<SystemIntegrationHealth>> {
  SystemHealthNotifier() : super(_initialServices());

  static List<SystemIntegrationHealth> _initialServices() {
    final now = DateTime.now();
    return [
      SystemIntegrationHealth(
        id: 'enabiz',
        serviceName: 'e-Nabız Servisi',
        endpointLabel: 'saglik.gov.tr/enabiz/v2',
        status: IntegrationStatus.online,
        latencyMs: 84,
        uptimePercent: 99.94,
        lastCheckedAt: now,
      ),
      SystemIntegrationHealth(
        id: 'kizilay',
        serviceName: 'Kızılay Ulusal Stok API',
        endpointLabel: 'api.kizilay.org.tr/kan-stok',
        status: IntegrationStatus.online,
        latencyMs: 112,
        uptimePercent: 99.89,
        lastCheckedAt: now,
      ),
      SystemIntegrationHealth(
        id: 'sms_otp',
        serviceName: 'SMS OTP Ağ Geçidi',
        endpointLabel: 'otp.kamu-gateway.tr/v1',
        status: IntegrationStatus.online,
        latencyMs: 65,
        uptimePercent: 99.97,
        lastCheckedAt: now,
      ),
      SystemIntegrationHealth(
        id: 'iot_cold_chain',
        serviceName: 'Soğuk Zincir IoT Sensörleri',
        endpointLabel: 'mqtt://coldchain.kan.gov.tr',
        status: IntegrationStatus.degraded,
        latencyMs: 318,
        uptimePercent: 99.41,
        lastCheckedAt: now,
      ),
    ];
  }

  /// Anlık gecikme ve kontrol zamanını yeniler.
  void refreshAll() {
    final now = DateTime.now();
    state = [
      for (var i = 0; i < state.length; i++)
        state[i].copyWith(
          latencyMs: state[i].status == IntegrationStatus.online
              ? 60 + ((now.second + i * 17) % 55)
              : state[i].latencyMs,
          lastCheckedAt: now,
        ),
    ];
  }

  /// Test / sunum amaçlı servis durumunu Çevrimiçi <-> Yavaşlama/Kesinti arasında değiştirir.
  void toggleIncidentSimulation(String serviceId) {
    final now = DateTime.now();
    state = [
      for (final s in state)
        if (s.id == serviceId)
          s.status == IntegrationStatus.online
              ? s.copyWith(
                  status: IntegrationStatus.outage,
                  latencyMs: 1450,
                  uptimePercent: (s.uptimePercent - 0.15).clamp(95.0, 100.0),
                  lastCheckedAt: now,
                )
              : s.copyWith(
                  status: IntegrationStatus.online,
                  latencyMs: 82,
                  uptimePercent: 99.95,
                  lastCheckedAt: now,
                )
        else
          s,
    ];
  }
}

final systemHealthProvider =
    StateNotifierProvider<SystemHealthNotifier, List<SystemIntegrationHealth>>(
  (ref) => SystemHealthNotifier(),
);
