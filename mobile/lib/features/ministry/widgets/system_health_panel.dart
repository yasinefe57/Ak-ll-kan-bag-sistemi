import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/system_health_models.dart';
import '../providers/system_health_provider.dart';

/// Bakanlık / Ulusal Komuta Merkezi Entegrasyon & Sistem Sağlığı İzleme Paneli (RBAC korumalı).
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

    return Card(
      key: const Key('ministry_system_health_panel'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.monitor_heart_outlined,
                    color: AppTheme.primaryRed),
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
            const SizedBox(height: 8),
            for (final svc in services)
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
                child: Row(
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
                                fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          Text(
                            '${svc.endpointLabel} • ${svc.latencyMs} ms • Uptime %${svc.uptimePercent.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontSize: 11.5, color: AppTheme.slateMuted),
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
              ),
          ],
        ),
      ),
    );
  }
}
