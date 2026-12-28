import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../notifications/models/notification_models.dart';
import '../../notifications/providers/notification_provider.dart';
import '../../request/models/blood_request_model.dart';
import '../models/system_health_models.dart';

class SystemIncidentLogNotifier
    extends StateNotifier<List<SystemIncidentLogEntry>> {
  SystemIncidentLogNotifier() : super(const []);

  void addEntry(SystemIncidentLogEntry entry) {
    state = [entry, ...state.take(49)];
  }
}

final systemIncidentLogProvider = StateNotifierProvider<
    SystemIncidentLogNotifier, List<SystemIncidentLogEntry>>(
  (ref) => SystemIncidentLogNotifier(),
);

class SystemHealthNotifier extends StateNotifier<List<SystemIntegrationHealth>> {
  SystemHealthNotifier([this._ref]) : super(_initialServices());

  final Ref? _ref;
  int _incidentSeq = 0;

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

  static String _fallbackDescriptionFor(String serviceId, bool isOutage) {
    if (!isOutage) {
      return 'Standart canlı entegrasyon akışı yeniden devreye alındı.';
    }
    switch (serviceId) {
      case 'iot_cold_chain':
        return 'Aktif transferlerde manuel soğuk zincir kontrolü uyarısı ve kritik Bildirim alarmı tetiklendi.';
      case 'enabiz':
        return 'Donör/Hastane uygunluk ekranlarında manuel tarama anketi zorunlu moduna geçildi.';
      case 'sms_otp':
        return 'Yedek İletişim Kanalı Aktif: Uygulama İçi Push Bildirim rozeti devreye alındı.';
      case 'kizilay':
        return 'Ulusal Stok ekranları Önbellek (Cache) Moduna geçirildi.';
      default:
        return 'Yedek çalışma modu devreye alındı.';
    }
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

  /// Kaos / Dayanıklılık simülasyonu: servis durumunu Çevrimiçi <-> Kesinti arasında
  /// değiştirir, ilgili modül yedekleme davranışlarını ve Incident Log'u tetikler.
  void toggleIncidentSimulation(String serviceId) {
    final now = DateTime.now();
    SystemIntegrationHealth? affected;
    var enteredOutage = false;

    state = [
      for (final s in state)
        if (s.id == serviceId)
          () {
            final toOutage = s.status == IntegrationStatus.online;
            enteredOutage = toOutage;
            final updated = toOutage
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
                  );
            affected = updated;
            return updated;
          }()
        else
          s,
    ];

    if (affected == null) return;
    _incidentSeq++;
    final fallback = _fallbackDescriptionFor(serviceId, enteredOutage);

    _ref?.read(systemIncidentLogProvider.notifier).addEntry(
          SystemIncidentLogEntry(
            id: 'inc-${now.microsecondsSinceEpoch}-$_incidentSeq',
            serviceId: affected!.id,
            serviceName: affected!.serviceName,
            timestamp: now,
            isOutage: enteredOutage,
            message: enteredOutage
                ? '${affected!.serviceName} KESİNTİ TESTİ başlatıldı (Gecikme: ${affected!.latencyMs} ms)'
                : '${affected!.serviceName} NORMALE ALINDI (Gecikme: ${affected!.latencyMs} ms)',
            fallbackAction: fallback,
          ),
        );

    // Soğuk Zincir IoT kesintisinde Bildirim Merkezi'ne kritik alarm düşür
    if (serviceId == 'iot_cold_chain' && enteredOutage) {
      _ref?.read(notificationCenterProvider.notifier).addIncomingNotification(
            EmergencyCallNotification(
              id: 'iot-alarm-${now.microsecondsSinceEpoch}',
              requestId: 'sys-iot-outage',
              bloodGroup: 'IoT',
              hospitalName:
                  'KRİTİK ALARM: IoT sıcaklık verisi alınamıyor — Manuel soğuk zincir kontrolü gerekli',
              approximateArea: 'Aktif Soğuk Zincir Transferleri (Ulusal)',
              distanceKm: 0.0,
              urgency: RequestUrgency.critical,
              unitsNeeded: 1,
              receivedAt: now,
            ),
          );
    }
  }
}

final systemHealthProvider =
    StateNotifierProvider<SystemHealthNotifier, List<SystemIntegrationHealth>>(
  (ref) => SystemHealthNotifier(ref),
);

/// İlgili servislerin kesinti durumunu tek satırda izlemek için türetilmiş provider'lar.
final isIotColdChainOutageProvider = Provider<bool>((ref) {
  return ref.watch(
    systemHealthProvider.select(
      (list) => list.any(
        (s) => s.id == 'iot_cold_chain' && s.status == IntegrationStatus.outage,
      ),
    ),
  );
});

final isEnabizOutageProvider = Provider<bool>((ref) {
  return ref.watch(
    systemHealthProvider.select(
      (list) => list.any(
        (s) => s.id == 'enabiz' && s.status == IntegrationStatus.outage,
      ),
    ),
  );
});

final isSmsOtpOutageProvider = Provider<bool>((ref) {
  return ref.watch(
    systemHealthProvider.select(
      (list) => list.any(
        (s) => s.id == 'sms_otp' && s.status == IntegrationStatus.outage,
      ),
    ),
  );
});

final isKizilayApiOutageProvider = Provider<bool>((ref) {
  return ref.watch(
    systemHealthProvider.select(
      (list) => list.any(
        (s) => s.id == 'kizilay' && s.status == IntegrationStatus.outage,
      ),
    ),
  );
});
