import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../models/iso15189_calibration_models.dart';
import '../services/iso15189_calibration_service.dart';

/// Faz V2-14: ISO 15189 Merkez Akreditasyon, Cihaz Kalibrasyonu ve EQA Denetimi Paneli.
class Iso15189CalibrationPanel extends ConsumerWidget {
  const Iso15189CalibrationPanel({
    super.key,
    required this.actorRole,
    required this.actorName,
  });

  final String actorRole;
  final String actorName;

  bool get _hasAccess => actorRole == 'hospital' || actorRole == 'ministry';

  Color _statusColor(CalibrationStatus status) {
    switch (status) {
      case CalibrationStatus.valid:
        return AppTheme.successGreen;
      case CalibrationStatus.dueSoon:
        return AppTheme.warningAmber;
      case CalibrationStatus.expiredBlocked:
        return AppTheme.primaryRed;
    }
  }

  IconData _deviceIcon(IsoDeviceType type) {
    switch (type) {
      case IsoDeviceType.refrigerator:
        return Icons.ac_unit_outlined;
      case IsoDeviceType.centrifuge:
        return Icons.autorenew_outlined;
      case IsoDeviceType.screeningAnalyzer:
        return Icons.science_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_hasAccess) {
      return Container(
        key: const Key('iso15189_rbac_denied'),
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
                'ISO 15189 Kalibrasyon Denetimi yalnızca Hastane ve Bakanlık rollerine açıktır.',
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

    final devices = ref.watch(
      iso15189CalibrationProvider.select((s) => s.devices),
    );
    final accreditationScore = ref.watch(
      iso15189CalibrationProvider.select((s) => s.accreditationScorePercent),
    );
    final validCount = ref.watch(
      iso15189CalibrationProvider
          .select((s) => s.countByStatus(CalibrationStatus.valid)),
    );
    final dueSoonCount = ref.watch(
      iso15189CalibrationProvider
          .select((s) => s.countByStatus(CalibrationStatus.dueSoon)),
    );
    final blockedCount = ref.watch(
      iso15189CalibrationProvider
          .select((s) => s.countByStatus(CalibrationStatus.expiredBlocked)),
    );
    final isoAuditLogs = ref.watch(
      auditLogProvider.select(
        (logs) => logs
            .where(
              (l) =>
                  l.action == AuditAction.iso15189DeviceBlocked ||
                  l.action == AuditAction.iso15189CalibrationRenewed,
            )
            .toList(),
      ),
    );

    return Column(
      key: const Key('iso15189_calibration_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ISO 15189 Özet Kartı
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
                      Icon(
                        Icons.verified_outlined,
                        color: AppTheme.primaryRed,
                      ),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'ISO 15189 Akreditasyon & Kalibrasyon Denetimi',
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
                    key: const Key('iso15189_audit_scan_btn'),
                    onPressed: () {
                      final newBlocks = ref
                          .read(iso15189CalibrationProvider.notifier)
                          .runCalibrationAuditCheck(
                            actorName: actorName,
                            actorRole: actorRole,
                          );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: newBlocks > 0
                                ? AppTheme.primaryRed
                                : AppTheme.successGreen,
                            content: Text(
                              newBlocks > 0
                                  ? '$newBlocks cihaz kalibrasyon aşımı nedeniyle kırmızı blokaja alındı ve Audit Log işlendi.'
                                  : 'ISO 15189 kalibrasyon denetimi tamamlandı.',
                            ),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      backgroundColor: AppTheme.darkNavy,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.fact_check_outlined, size: 18),
                    label: const Text('Denetim Taraması Çalıştır'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _metricBadge(
                    'ISO 15189 Akreditasyon',
                    '%${accreditationScore.toStringAsFixed(1)}',
                    accreditationScore >= 90
                        ? AppTheme.successGreen
                        : AppTheme.warningAmber,
                  ),
                  _metricBadge(
                    'Geçerli Cihaz',
                    '$validCount Cihaz',
                    AppTheme.successGreen,
                  ),
                  _metricBadge(
                    'Yaklaşan (Sarı)',
                    '$dueSoonCount Cihaz',
                    AppTheme.warningAmber,
                  ),
                  _metricBadge(
                    'Kısıtlı / Blokaj (Kırmızı)',
                    '$blockedCount Cihaz',
                    AppTheme.primaryRed,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        const Text(
          'Cihaz Kalibrasyon & Dış Kalite Kontrol (EQA) Envanteri',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),

        ...devices.map((device) {
          final status = device.computeStatus();
          final statusColor = _statusColor(status);
          final remaining = device.daysRemaining();
          final remainingText = remaining < 0
              ? '${remaining.abs()} gün gecikti'
              : '$remaining gün kaldı';

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              key: Key('iso_device_card_${device.id}'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: status == CalibrationStatus.expiredBlocked
                    ? const Color(0xFFFFF5F5)
                    : AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: status == CalibrationStatus.expiredBlocked
                      ? AppTheme.primaryRed
                      : status == CalibrationStatus.dueSoon
                          ? AppTheme.warningAmber
                          : AppTheme.borderLight,
                  width: status == CalibrationStatus.valid ? 1 : 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _deviceIcon(device.deviceType),
                        color: statusColor,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${device.name} (${device.deviceCode})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '${device.deviceType.label} • ${device.centerName}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.slateMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withAlpha(28),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          status.label,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      Text(
                        'Kalibrasyon: $remainingText',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                      Text(
                        'EQA Puanı: %${device.eqaScorePercent.toStringAsFixed(1)} (${device.eqaResult.label})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    device.maintenanceNote,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.slateMuted,
                    ),
                  ),
                  if (status == CalibrationStatus.expiredBlocked ||
                      status == CalibrationStatus.dueSoon) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        key: Key('iso_renew_btn_${device.id}'),
                        onPressed: () {
                          final ok = ref
                              .read(iso15189CalibrationProvider.notifier)
                              .renewDeviceCalibration(
                                deviceId: device.id,
                                actorName: actorName,
                                actorRole: actorRole,
                              );
                          if (ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppTheme.successGreen,
                                content: Text(
                                  '${device.deviceCode} kalibrasyonu yenilendi ve kullanım kilidi açıldı.',
                                ),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          backgroundColor: statusColor,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.build_circle_outlined, size: 18),
                        label: const Text('Kalibrasyonu Yenile & Onayla'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),

        if (isoAuditLogs.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text(
            'ISO 15189 Değiştirilemez Denetim Günlüğü (Audit Log)',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          ...isoAuditLogs.take(5).map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                key: Key('iso_audit_entry_${entry.id}'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F6F8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${entry.action.label} • Hedef: ${entry.targetId}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.detail,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Yetkili (KVKK Maskeli): ${entry.actorLabel}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _metricBadge(String label, String value, Color color) {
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
              fontSize: 14,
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
