import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/system_health_models.dart';
import '../providers/system_health_provider.dart';

/// Bakanlık / Ulusal Komuta Merkezi Entegrasyon & Sistem Sağlığı İzleme Paneli (RBAC korumalı).
/// Gerçekçi Kaos / Dayanıklılık Simülasyonu ve Canlı Olay & Kurtarma Günlüğü içerir.
class SystemHealthPanel extends ConsumerWidget {
  const SystemHealthPanel({super.key});

  Color _statusColor(IntegrationStatus status) {
    switch (status) {
      case IntegrationStatus.online:
        return AppTheme.successGreen;
      case IntegrationStatus.degraded:
        return AppTheme.warningAmber;
      case IntegrationStatus.outage:
        return AppTheme.primaryRed;
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String? _activeFallbackLabel(SystemIntegrationHealth svc) {
    if (svc.status != IntegrationStatus.outage) return null;
    switch (svc.id) {
      case 'iot_cold_chain':
        return 'Fallback Aktif: Manuel soğuk zincir kontrolü & Bildirim alarmı';
      case 'enabiz':
        return 'Fallback Aktif: Manuel tarama anketi zorunlu';
      case 'sms_otp':
        return 'Yedek İletişim Kanalı Aktif: Uygulama İçi Push Bildirim';
      case 'kizilay':
        return 'Fallback Aktif: Önbellek (Cache) Modu — Son senkronize veri';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider.select((s) => s.user?.role));
    if (role != null && role != AuthRole.admin) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(14),
          child: Text(
            'Sistem Sağlığı izleme paneli yalnızca Bakanlık / Komuta Merkezi yetkisine açıktır.',
            style: TextStyle(color: AppTheme.primaryRedDark),
          ),
        ),
      );
    }

    final services = ref.watch(systemHealthProvider);
    final incidentLogs = ref.watch(systemIncidentLogProvider);
    final smsOutage = ref.watch(isSmsOtpOutageProvider);

    return Card(
      key: const Key('ministry_system_health_panel'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.monitor_heart_outlined,
                  color: AppTheme.primaryRed,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Entegrasyon & Sistem Sağlığı (DevOps)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
                TextButton.icon(
                  key: const Key('system_health_refresh_btn'),
                  onPressed: () =>
                      ref.read(systemHealthProvider.notifier).refreshAll(),
                  icon: const Icon(Icons.refresh, size: 17),
                  label: const Text('Yenile'),
                ),
              ],
            ),
            if (smsOutage) ...[
              const SizedBox(height: 6),
              Container(
                key: const Key('sms_otp_fallback_badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF3B82F6)),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 16,
                      color: Color(0xFF1D4ED8),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Yedek İletişim Kanalı Aktif: Uygulama İçi Push Bildirim',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            for (final svc in services) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: svc.status == IntegrationStatus.online
                        ? AppTheme.borderLight
                        : _statusColor(svc.status),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _statusColor(svc.status),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                svc.serviceName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '${svc.endpointLabel} • ${svc.latencyMs} ms • Uptime %${svc.uptimePercent.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.slateMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          key: Key('sim_health_${svc.id}'),
                          onPressed: () => ref
                              .read(systemHealthProvider.notifier)
                              .toggleIncidentSimulation(svc.id),
                          child: Text(
                            svc.status == IntegrationStatus.online
                                ? 'Kesinti Testi'
                                : 'Normale Al',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _statusColor(svc.status),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_activeFallbackLabel(svc) != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRed.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _activeFallbackLabel(svc)!,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryRedDark,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(Icons.history_toggle_off, size: 17, color: AppTheme.darkNavy),
                SizedBox(width: 6),
                Text(
                  'Canlı Olay & Kurtarma Günlüğü (Incident Log)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppTheme.darkNavy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              key: const Key('system_health_incident_log'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: incidentLogs.isEmpty
                  ? const Text(
                      'Henüz kesinti simülasyonu veya kurtarma olayı kaydedilmedi. Herhangi bir serviste "Kesinti Testi" başlattığınızda olaylar zaman damgalı olarak burada izlenir.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final entry in incidentLogs.take(8))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (entry.isOutage
                                            ? AppTheme.primaryRed
                                            : AppTheme.successGreen)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    _formatTime(entry.timestamp),
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: entry.isOutage
                                          ? AppTheme.primaryRedDark
                                          : AppTheme.successGreen,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.message,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.darkNavy,
                                        ),
                                      ),
                                      Text(
                                        entry.fallbackAction,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.slateMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
