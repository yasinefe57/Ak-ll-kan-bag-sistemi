import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/resource_consumable_models.dart';
import '../services/resource_consumable_service.dart';

/// Faz V2-14: Kaynak, Bağış Koltuğu, Cihaz Kapasitesi ve Kritik Sarf Malzeme Paneli.
/// Hastane/Hekim Portalı ve Ulusal Komuta Merkezi içinde lazy-loaded olarak sunulur.
class ResourceConsumablePanel extends ConsumerWidget {
  const ResourceConsumablePanel({
    super.key,
    required this.actorRole,
    required this.actorName,
  });

  final String actorRole;
  final String actorName;

  bool get _hasAccess => actorRole == 'hospital' || actorRole == 'ministry';

  Color _equipmentColor(EquipmentStatus status) {
    switch (status) {
      case EquipmentStatus.active:
        return AppTheme.successGreen;
      case EquipmentStatus.maintenance:
        return AppTheme.warningAmber;
      case EquipmentStatus.faulty:
        return AppTheme.primaryRed;
    }
  }

  Color _orderStatusColor(SupplyOrderStatus status) {
    switch (status) {
      case SupplyOrderStatus.pending:
        return AppTheme.warningAmber;
      case SupplyOrderStatus.approved:
        return const Color(0xFF1D4ED8);
      case SupplyOrderStatus.inTransit:
        return AppTheme.successGreen;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_hasAccess) {
      return Container(
        key: const Key('resource_consumable_rbac_denied'),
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
                'Bu modüle yalnızca Hastane veya Bakanlık Komuta Merkezi rolleri erişebilir.',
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

    final chairOccupancy = ref.watch(
      resourceConsumableProvider.select((s) => s.overallChairOccupancyPercent),
    );
    final totalOccupiedChairs = ref.watch(
      resourceConsumableProvider.select((s) => s.totalOccupiedChairs),
    );
    final totalActiveChairs = ref.watch(
      resourceConsumableProvider.select((s) => s.totalActiveChairs),
    );
    final activeEquipCount = ref.watch(
      resourceConsumableProvider.select((s) => s.activeEquipmentCount),
    );
    final totalEquipCount = ref.watch(
      resourceConsumableProvider.select((s) => s.equipments.length),
    );
    final criticalCount = ref.watch(
      resourceConsumableProvider.select((s) => s.criticalConsumableCount),
    );
    final openOrderCount = ref.watch(
      resourceConsumableProvider.select((s) => s.openSupplyOrderCount),
    );
    final chairSummaries = ref.watch(
      resourceConsumableProvider.select((s) => s.chairSummaries),
    );
    final equipments = ref.watch(
      resourceConsumableProvider.select((s) => s.equipments),
    );
    final consumables = ref.watch(
      resourceConsumableProvider.select((s) => s.consumables),
    );
    final supplyOrders = ref.watch(
      resourceConsumableProvider.select((s) => s.supplyOrders),
    );

    return Column(
      key: const Key('resource_consumable_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Başlık ve KPI Özeti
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
              const Row(
                children: [
                  Icon(Icons.inventory_2_outlined, color: AppTheme.primaryRed),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Kaynak, Cihaz Kapasitesi & Sarf Malzeme Yönetimi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Bağış koltuğu doluluğu, aferez/santrifüj cihaz durumları ve NAT/ELISA kit ile kan torbası kritik stok takibi.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _kpiChip(
                    'Koltuğun Doluluğu',
                    '%$chairOccupancy ($totalOccupiedChairs/$totalActiveChairs)',
                    AppTheme.darkNavy,
                  ),
                  _kpiChip(
                    'Aktif Cihaz',
                    '$activeEquipCount / $totalEquipCount',
                    AppTheme.successGreen,
                  ),
                  _kpiChip(
                    'Kritik Sarf Uyarısı',
                    '$criticalCount Kalem',
                    criticalCount > 0
                        ? AppTheme.primaryRed
                        : AppTheme.successGreen,
                  ),
                  _kpiChip(
                    'Açık Tedarik Talebi',
                    '$openOrderCount Talep',
                    const Color(0xFF1D4ED8),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (criticalCount > 0) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('resource_critical_red_banner'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.primaryRed),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppTheme.primaryRed,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'KIRMIZI UYARI: $criticalCount kritik sarf malzeme / test kiti eşik değerin altında. Tek tıkla Merkezi Tedarik Talebi oluşturun.',
                    style: const TextStyle(
                      color: AppTheme.primaryRedDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 14),
        const Text(
          'Kritik Sarf Malzemesi & Reaktif Stokları',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ...consumables.map((item) {
          final hasOrder = supplyOrders.any((o) => o.itemId == item.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              key: Key('consumable_card_${item.id}'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: item.isCritical
                      ? AppTheme.primaryRed
                      : AppTheme.borderLight,
                  width: item.isCritical ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.category.label} • ${item.centerName}',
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
                          color: item.isCritical
                              ? const Color(0xFFFEE2E2)
                              : const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          item.isCritical ? 'KRİTİK EŞİK ALTI' : 'STOK YETERLİ',
                          style: TextStyle(
                            color: item.isCritical
                                ? AppTheme.primaryRedDark
                                : AppTheme.successGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: item.fillRatio,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFF1EBF0),
                      color: item.isCritical
                          ? AppTheme.primaryRed
                          : AppTheme.successGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Mevcut: ${item.currentStock} ${item.unit} / Eşik: ${item.criticalThreshold} ${item.unit} • Tahmini ${item.estimatedDaysLeft} gün',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                      if (item.isCritical)
                        ElevatedButton.icon(
                          key: Key('supply_request_btn_${item.id}'),
                          onPressed: hasOrder
                              ? null
                              : () {
                                  final order = ref
                                      .read(resourceConsumableProvider.notifier)
                                      .createCentralSupplyOrder(
                                        itemId: item.id,
                                        actorName: actorName,
                                        actorRole: actorRole,
                                      );
                                  if (order != null && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: AppTheme.successGreen,
                                        content: Text(
                                          '${item.name} için ${order.requestedQuantity} ${item.unit} Merkezi Tedarik Talebi oluşturuldu.',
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
                          icon: Icon(
                            hasOrder
                                ? Icons.check_circle_outline
                                : Icons.local_shipping_outlined,
                            size: 18,
                          ),
                          label: Text(
                            hasOrder
                                ? 'Talep Oluşturuldu'
                                : 'Merkezi Tedarik Talebi Oluştur',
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
          'Bağış Koltuğu & Aferez / Santrifüj Kapasitesi',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: chairSummaries.map((chair) {
            return SizedBox(
              width: 260,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chair.centerName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dolu Koltuk: ${chair.occupiedChairs}/${chair.activeChairs} (Toplam ${chair.totalChairs}) • %${chair.occupancyPercent}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        ...equipments.map((eq) {
          final color = _equipmentColor(eq.status);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: Row(
                children: [
                  Icon(Icons.biotech_outlined, color: color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eq.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          '${eq.equipmentType} • ${eq.centerName} • ${eq.lastMaintenanceLabel}',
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
                      color: color.withAlpha(28),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      eq.status.label,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),

        if (supplyOrders.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Merkezi Tedarik Talepleri Takibi',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ...supplyOrders.map((order) {
            final statusColor = _orderStatusColor(order.status);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                key: Key('supply_order_card_${order.id}'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${order.itemName} (${order.requestedQuantity} ${order.unit})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          '${order.centerName} • Talep Eden: ${order.requestedByMasked}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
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
                            order.status.label,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                        if (actorRole == 'ministry' &&
                            order.status != SupplyOrderStatus.inTransit) ...[
                          const SizedBox(width: 8),
                          OutlinedButton(
                            key: Key('advance_supply_btn_${order.id}'),
                            onPressed: () {
                              ref
                                  .read(resourceConsumableProvider.notifier)
                                  .advanceSupplyOrderStatus(
                                    order.id,
                                    actorName: actorName,
                                    actorRole: actorRole,
                                  );
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                            ),
                            child: Text(
                              order.status == SupplyOrderStatus.pending
                                  ? 'Onayla'
                                  : 'Sevk Et',
                            ),
                          ),
                        ],
                      ],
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

  Widget _kpiChip(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withAlpha(18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withAlpha(65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: accent,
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
