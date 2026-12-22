import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/asos_afad_bridge_provider.dart';

/// 112 Acil (ASOS) & AFAD Entegrasyon Köprüsü kartı.
/// - Komuta Merkezi'nde vaka simülasyonu tetikler.
/// - Hastane Portalı'nda gelen ön hazırlık istemlerini O Rh- stok ayırarak onaylar.
class AsosAfadBridgeCard extends ConsumerWidget {
  const AsosAfadBridgeCard({
    super.key,
    required this.isHospitalPortal,
  });

  final bool isHospitalPortal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bridge = ref.watch(asosAfadBridgeProvider);

    return Card(
      key: Key(
        isHospitalPortal
            ? 'hospital_asos_bridge_card'
            : 'ministry_asos_bridge_card',
      ),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: bridge.pendingCount > 0
              ? AppTheme.primaryRed.withOpacity(0.45)
              : const Color(0xFFE7DCE0),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.emergency_share_outlined,
                    color: AppTheme.primaryRed,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '112 Acil (ASOS) & AFAD Köprüsü',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Ambulans yoldayken en yakın travma merkezine otomatik O Rh- ön hazırlık',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (!isHospitalPortal) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    key: const Key('asos_trigger_accident_btn'),
                    onPressed: () {
                      final order = ref
                          .read(asosAfadBridgeProvider.notifier)
                          .triggerIncident(
                            type: AsosAfadIncidentType.majorTrafficAccident,
                          );
                      ref.read(auditLogProvider.notifier).record(
                            action: AuditAction.asosPreAlertDispatched,
                            actorName: 'Bakanlık Komuta',
                            actorRole: 'ministry',
                            targetId: order.incidentCode,
                            detail:
                                '${order.targetTraumaCenter} için ${order.unitsRequested} ünite 0- ön hazırlık',
                          );
                    },
                    icon: const Icon(Icons.car_crash_outlined, size: 18),
                    label: const Text('112 Büyük Kaza Simüle Et'),
                  ),
                  OutlinedButton.icon(
                    key: const Key('afad_trigger_disaster_btn'),
                    onPressed: () {
                      final order = ref
                          .read(asosAfadBridgeProvider.notifier)
                          .triggerIncident(
                            type: AsosAfadIncidentType.naturalDisaster,
                          );
                      ref.read(auditLogProvider.notifier).record(
                            action: AuditAction.asosPreAlertDispatched,
                            actorName: 'Bakanlık Komuta',
                            actorRole: 'ministry',
                            targetId: order.incidentCode,
                            detail:
                                '${order.targetTraumaCenter} için ${order.unitsRequested} ünite 0- afet ön hazırlık',
                          );
                    },
                    icon: const Icon(Icons.landslide_outlined, size: 18),
                    label: const Text('AFAD Afet Vakası Simüle Et'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            if (bridge.orders.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F5F7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: AppTheme.successGreen,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Aktif 112 ASOS / AFAD ön hazırlık çağrısı bulunmuyor. Sistem dinlemede.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final order in bridge.orders)
                Container(
                  key: Key('asos_order_${order.incidentCode}'),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: order.status == AsosPreAlertStatus.pendingHospital
                        ? AppTheme.primaryRed.withOpacity(0.06)
                        : AppTheme.successGreen.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: order.status == AsosPreAlertStatus.pendingHospital
                          ? AppTheme.primaryRed.withOpacity(0.3)
                          : AppTheme.successGreen.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryRed,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${order.bloodGroup} • ${order.unitsRequested} Ünite',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${order.incidentCode} • ETA ${order.ambulanceEtaMinutes} dk',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${order.incidentType.label} — ${order.locationSummary}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Travma Merkezi: ${order.targetTraumaCenter}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            order.status.label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: order.status ==
                                      AsosPreAlertStatus.pendingHospital
                                  ? AppTheme.primaryRedDark
                                  : AppTheme.successGreen,
                            ),
                          ),
                          if (isHospitalPortal &&
                              order.status ==
                                  AsosPreAlertStatus.pendingHospital)
                            ElevatedButton(
                              key: Key('asos_reserve_${order.incidentCode}'),
                              onPressed: () {
                                ref
                                    .read(asosAfadBridgeProvider.notifier)
                                    .reserveStockForOrder(order.id);
                                ref.read(auditLogProvider.notifier).record(
                                      action: AuditAction.asosStockReserved,
                                      actorName: 'Hastane Hekimi',
                                      actorRole: 'hospital',
                                      targetId: order.incidentCode,
                                      detail:
                                          '${order.unitsRequested} ünite ${order.bloodGroup} ön hazırlık stoğu ayrıldı',
                                    );
                              },
                              child: const Text('Stok Ayır ve Onayla'),
                            ),
                        ],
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
