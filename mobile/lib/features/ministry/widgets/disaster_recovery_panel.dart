import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/disaster_recovery_models.dart';
import '../services/disaster_recovery_service.dart';

/// Faz V2-14+: Afet & Kriz Anı Operasyon Sürekliliği (DR) Monitörü Paneli.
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
      case DataCenterHealth.offline:
        return AppTheme.primaryRed;
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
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
                'Afet & Kriz Anı Operasyon Sürekliliği (DR) Monitörü yalnızca Bakanlık Komuta Merkezi rolüne açıktır.',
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

    final drState = ref.watch(disasterRecoveryProvider);
    final nodes = drState.nodes;
    final currentRpo = drState.currentRpoSeconds;
    final targetRpo = drState.rpoTargetSeconds;
    final currentRto = drState.currentRtoSeconds;
    final targetRto = drState.rtoTargetSeconds;
    final avgSync = drState.averageSyncPercent;
    final isRpoOk = drState.isRpoWithinSla;
    final isRtoOk = drState.isRtoWithinSla;
    final drillHistory = drState.drillHistory;
    final continuityLogs = drState.continuityLogs;

    return Column(
      key: const Key('disaster_recovery_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Üst SLA & Afet Operasyon Sürekliliği Kontrol Kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: drState.isFailoverMode
                  ? const Color(0xFF1D4ED8)
                  : AppTheme.borderLight,
              width: drState.isFailoverMode ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryRed.withAlpha(22),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Afet & Kriz Anı Operasyon Sürekliliği (DR)',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Veri merkezi kesintisinde hastane Lite/Offline geçişi, yedek BKM kan sevkiyat rotaları ve acil çağrı kuyruğu kesintisiz yönetilir.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    key: const Key('dr_failover_drill_btn'),
                    onPressed: (drState.isDrillRunning || drState.isFailoverMode)
                        ? null
                        : () async {
                            final rec = await ref
                                .read(disasterRecoveryProvider.notifier)
                                .startStepByStepFailoverDrill(
                                  actorName: actorName,
                                  actorRole: actorRole,
                                );
                            if (rec != null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: AppTheme.successGreen,
                                  content: Text(
                                    'Afet Failover tatbikatı tamamlandı: ${rec.toCenterName} birincil moda geçti (RTO: ${rec.measuredRtoSeconds} sn, RPO: ${rec.rpoDataLossSeconds} sn).',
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
                    icon: drState.isDrillRunning
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.swap_horiz_rounded, size: 18),
                    label: Text(
                      drState.isDrillRunning
                          ? 'Tatbikat Yürütülüyor (${drState.currentStepIndex}/4)...'
                          : 'Felaket Kurtarma (Failover) Tatbikatı Başlat',
                    ),
                  ),
                  if (drState.isFailoverMode && !drState.isDrillRunning)
                    OutlinedButton.icon(
                      key: const Key('dr_restore_normal_btn'),
                      onPressed: () {
                        ref
                            .read(disasterRecoveryProvider.notifier)
                            .restoreNormalOperation(
                              actorName: actorName,
                              actorRole: actorRole,
                            );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: AppTheme.successGreen,
                            content: Text(
                              'Normal operasyona dönüldü: Ankara Ana Veri Merkezi (DC-01) tekrar birincil modda.',
                            ),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: AppTheme.successGreen,
                        side: const BorderSide(color: AppTheme.successGreen),
                      ),
                      icon: const Icon(Icons.restore_rounded, size: 18),
                      label: const Text(
                        'Normal Operasyona Dön',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                ],
              ),
              if (drState.isDrillRunning && drState.currentStepLabel != null) ...[
                const SizedBox(height: 12),
                Container(
                  key: const Key('dr_live_progress_banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.warningAmber),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        drState.currentStepLabel!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF92400E),
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: drState.currentStepIndex / 4.0,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(99),
                        color: AppTheme.warningAmber,
                        backgroundColor: const Color(0xFFFEF3C7),
                      ),
                    ],
                  ),
                ),
              ],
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

        // Operasyonel Etki Durum Kartı (Kan Bağışı Operasyonuyla Bütünleşik)
        if (drState.hospitalsInLiteFallback ||
            drState.shipmentsRerouted ||
            drState.emergencyQueueSynced) ...[
          const SizedBox(height: 12),
          Container(
            key: const Key('dr_operational_impact_card'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF93C5FD)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.medical_services_outlined,
                      color: Color(0xFF1D4ED8),
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kan Bağışı Operasyonu — Afet Süreklilik Önlemleri Aktif',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _impactCheckRow(
                  active: drState.hospitalsInLiteFallback,
                  text:
                      'Etkilenen bölgedeki hastaneler otomatik Offline/Lite moda geçirildi',
                ),
                const SizedBox(height: 5),
                _impactCheckRow(
                  active: drState.shipmentsRerouted,
                  text:
                      'Aktif kan sevkiyat rotaları yedek bölge kan merkezlerine yönlendirildi',
                ),
                const SizedBox(height: 5),
                _impactCheckRow(
                  active: drState.emergencyQueueSynced,
                  text: 'Acil çağrı kuyruğu yedek sunucuda senkronize edildi',
                ),
              ],
            ),
          ),
        ],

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
                color: node.health == DataCenterHealth.offline
                    ? const Color(0xFFFEF2F2)
                    : AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: node.health == DataCenterHealth.offline
                      ? AppTheme.primaryRed
                      : node.role == DataCenterRole.primary
                          ? AppTheme.darkNavy
                          : AppTheme.borderLight,
                  width: (node.role == DataCenterRole.primary ||
                          node.health == DataCenterHealth.offline)
                      ? 1.5
                      : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        node.health == DataCenterHealth.offline
                            ? Icons.cloud_off_outlined
                            : Icons.storage_outlined,
                        color: healthColor,
                      ),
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
                        node.health == DataCenterHealth.offline
                            ? 'Gecikme: — (Devre Dışı)'
                            : 'Gecikme: ${node.latencyMs} ms',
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
        if (drillHistory.isEmpty && continuityLogs.isEmpty)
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
        else ...[
          for (final log in continuityLogs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                key: Key('dr_continuity_log_${log.id}'),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: log.isRecovery
                      ? const Color(0xFFECFDF5)
                      : log.isOperationalImpact
                          ? const Color(0xFFEFF6FF)
                          : AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: log.isRecovery
                        ? AppTheme.successGreen
                        : log.isOperationalImpact
                            ? const Color(0xFF93C5FD)
                            : AppTheme.borderLight,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.darkNavy.withAlpha(18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _formatTime(log.timestamp),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.title,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: log.isRecovery
                                  ? AppTheme.successGreen
                                  : AppTheme.darkNavy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            log.detail,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.slateMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          for (final drill in drillHistory)
            Padding(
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
                      '[${_formatTime(drill.timestamp)}] RTO: ${drill.measuredRtoSeconds} sn • RPO: ${drill.rpoDataLossSeconds} sn • Veri Tutarlılığı: %100',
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
            ),
        ],
      ],
    );
  }

  Widget _impactCheckRow({required bool active, required String text}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          active ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 16,
          color: active ? AppTheme.successGreen : AppTheme.slateMuted,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? AppTheme.darkNavy : AppTheme.slateMuted,
            ),
          ),
        ),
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
