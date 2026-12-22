import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/disaster_recovery_models.dart';
import '../services/disaster_recovery_service.dart';

/// Faz V2-14: Altyapı İş Sürekliliği & Felaket Kurtarma (DR) Monitörü Paneli.
/// Ulusal Komuta Merkezi içinde yalnızca `ministry` rolüne lazy-loaded olarak sunulur.
class DisasterRecoveryPanel extends ConsumerWidget {
  const DisasterRecoveryPanel({
    super.key,
    required this.actorRole,
    required this.actorName,
  });

  final String actorRole;
  final String actorName;

  bool get _hasAccess => actorRole == 'ministry';

  Color _healthColor(DataCenterHealth health) {
    switch (health) {
      case DataCenterHealth.healthy:
        return AppTheme.successGreen;
      case DataCenterHealth.degraded:
        return AppTheme.warningAmber;
      case DataCenterHealth.failoverActive:
        return const Color(0xFF1D4ED8);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_hasAccess) {
      return Container(
        key: const Key('dr_rbac_denied'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryRed),
        ),
        child: const Row(
          children: [
            Icon(Icons.lock_outline, color: AppTheme.primaryRedDark),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Altyapı İş Sürekliliği & DR Monitörü yalnızca Bakanlık Komuta Merkezi rolüne açıktır.',
                style: TextStyle(
                  color: AppTheme.primaryRedDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final nodes = ref.watch(
      disasterRecoveryProvider.select((s) => s.nodes),
    );
    final currentRpo = ref.watch(
      disasterRecoveryProvider.select((s) => s.currentRpoSeconds),
    );
    final targetRpo = ref.watch(
      disasterRecoveryProvider.select((s) => s.rpoTargetSeconds),
    );
    final currentRto = ref.watch(
      disasterRecoveryProvider.select((s) => s.currentRtoSeconds),
    );
    final targetRto = ref.watch(
      disasterRecoveryProvider.select((s) => s.rtoTargetSeconds),
    );
    final avgSync = ref.watch(
      disasterRecoveryProvider.select((s) => s.averageSyncPercent),
    );
    final isRpoOk = ref.watch(
      disasterRecoveryProvider.select((s) => s.isRpoWithinSla),
    );
    final isRtoOk = ref.watch(
      disasterRecoveryProvider.select((s) => s.isRtoWithinSla),
    );
    final drillHistory = ref.watch(
      disasterRecoveryProvider.select((s) => s.drillHistory),
    );

    return Column(
      key: const Key('disaster_recovery_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Üst SLA & DR Kontrol Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.dns_outlined, color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'İş Sürekliliği & Felaket Kurtarma (DR) Monitörü',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    key: const Key('dr_failover_drill_btn'),
                    onPressed: () {
                      final rec = ref
                          .read(disasterRecoveryProvider.notifier)
                          .executeFailoverDrill(
                            actorName: actorName,
                            actorRole: actorRole,
                          );
                      if (rec != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppTheme.successGreen,
                            content: Text(
                              'Failover tatbikatı tamamlandı: ${rec.toCenterName} birincil moda geçti (RTO: ${rec.measuredRtoSeconds} sn).',
                            ),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                    label: const Text('Felaket Kurtarma (Failover) Tatbikatı Başlat'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _slaBadge(
                    'Anlık RPO (Veri Kaybı)',
                    '$currentRpo sn (Hedef ≤ $targetRpo sn)',
                    isRpoOk ? AppTheme.successGreen : AppTheme.primaryRed,
                  ),
                  _slaBadge(
                    'Anlık RTO (Kurtarma)',
                    '$currentRto sn (Hedef ≤ $targetRto sn)',
                    isRtoOk ? AppTheme.successGreen : AppTheme.primaryRed,
                  ),
                  _slaBadge(
                    'Aktif-Aktif Senkronizasyon',
                    '%${avgSync.toStringAsFixed(2)}',
                    AppTheme.successGreen,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        const Text(
          'Aktif-Aktif Veri Merkezi Topolojisi',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),

        ...nodes.map((node) {
          final healthColor = _healthColor(node.health);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              key: Key('dr_node_card_${node.id}'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: node.role == DataCenterRole.primary
                      ? AppTheme.darkNavy
                      : AppTheme.borderLight,
                  width: node.role == DataCenterRole.primary ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.storage_outlined, color: healthColor),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              node.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '${node.role.label} • ${node.city}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.slateMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: healthColor.withAlpha(28),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          node.health.label,
                          style: TextStyle(
                            color: healthColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      Text(
                        'Replikasyon: %${node.replicationSyncPercent.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Gecikme: ${node.latencyMs} ms',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Aktif Oturum: ${node.activeConnections}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 10),
        const Text(
          'Failover Tatbikatı & İş Sürekliliği Günlüğü',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (drillHistory.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F6F8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderLight),
            ),
            child: const Text(
              'Henüz failover tatbikatı başlatılmadı. Yukarıdaki buton ile canlı kesintisiz geçiş tatbikatı gerçekleştirebilirsiniz.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
            ),
          )
        else
          ...drillHistory.map((drill) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                key: Key('dr_drill_record_${drill.id}'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.successGreen),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RTO: ${drill.measuredRtoSeconds} sn • RPO: ${drill.rpoDataLossSeconds} sn • Veri Tutarlılığı: %100',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: AppTheme.successGreen,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      drill.summary,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Başlatan (KVKK Maskeli): ${drill.initiatedByMasked}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _slaBadge(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 13.5,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.slateMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
