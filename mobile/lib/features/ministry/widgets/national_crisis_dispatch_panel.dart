import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/tr_provinces.dart';
import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/searchable_province_field.dart';
import '../providers/crisis_mode_provider.dart';
import '../providers/ministry_provider.dart';

/// Ulusal Komuta Ana Sayfası — Ulusal Kriz Masası & Bölgeler Arası Kan Sevkiyatı:
/// 1. 7 Bölgeyi kapsayan Acil Sevkiyat Önerisi & "Sevkiyat Emri Ver"
/// 2. Afet / Kırmızı Alarm Modu (Simülasyon) — İl bazlı toplu çağrı & komşu il mobilizasyonu
/// 3. Aktif Soğuk Zincir Sevkiyatları (Çıkış -> Hedef, Grup/Ünite, Sıcaklık Rozeti, ETA)
class NationalCrisisDispatchPanel extends ConsumerStatefulWidget {
  const NationalCrisisDispatchPanel({super.key});

  @override
  ConsumerState<NationalCrisisDispatchPanel> createState() =>
      _NationalCrisisDispatchPanelState();
}

class _NationalCrisisDispatchPanelState
    extends ConsumerState<NationalCrisisDispatchPanel> {
  static const String _allRegionsOption = 'Tümü (7 Bölge)';

  String _selectedRegion = _allRegionsOption;
  String _selectedDisasterProvince = 'İstanbul';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ministryCommandProvider);
    final notifier = ref.read(ministryCommandProvider.notifier);

    final recommendations = _selectedRegion == _allRegionsOption
        ? state.dispatchRecommendations
        : state.dispatchRecommendations
            .where((r) => r.region == _selectedRegion)
            .toList();

    final disaster = state.activeDisasterMobilization;

    return Card(
      key: const Key('national_crisis_dispatch_panel'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Modül Başlığı
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.crisis_alert_rounded,
                    color: AppTheme.primaryRed,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ulusal Kriz Masası & Bölgeler Arası Kan Sevkiyatı',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '7 bölge acil stok dengeleme, afet kırmızı alarm mobilizasyonu ve canlı soğuk zincir takibi',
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
            const SizedBox(height: 16),

            // 1. BÖLÜM: 7 Bölgeyi Kapsayan Acil Sevkiyat Önerisi
            Row(
              children: [
                const Icon(
                  Icons.swap_horiz_rounded,
                  size: 19,
                  color: AppTheme.primaryRed,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Acil Sevkiyat Önerisi (7 Bölge)',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${state.dispatchRecommendations.where((r) => !r.dispatched).length} Bekleyen Öneri',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final region in [_allRegionsOption, ...kTurkeySevenRegions])
                  ChoiceChip(
                    key: Key('dispatch_region_chip_$region'),
                    label: Text(region),
                    selected: _selectedRegion == region,
                    selectedColor: AppTheme.darkNavy,
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _selectedRegion == region
                          ? Colors.white
                          : AppTheme.darkNavy,
                    ),
                    onSelected: (_) => setState(() => _selectedRegion = region),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            for (final rec in recommendations)
              Container(
                key: Key('dispatch_rec_card_${rec.id}'),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: rec.dispatched
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: rec.dispatched
                        ? AppTheme.successGreen.withOpacity(0.45)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 200),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.darkNavy.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  rec.region,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.darkNavy,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${rec.fromProvince} (%${rec.fromFillPercent}) → ${rec.toProvince} (%${rec.toFillPercent})',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.darkNavy,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${rec.bloodGroup} • ${rec.units} Ünite ${rec.componentType} • Tahmini Varış: ${rec.estimatedEta}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.slateMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (rec.dispatched)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              size: 15,
                              color: AppTheme.successGreen,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Sevkiyat Emri Verildi',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.successGreen,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ElevatedButton.icon(
                        key: Key('dispatch_order_btn_${rec.id}'),
                        onPressed: () {
                          final shipment =
                              notifier.dispatchRegionalRecommendation(rec.id);
                          if (shipment != null) {
                            ref.read(auditLogProvider.notifier).record(
                                  action: AuditAction.nationalDispatchOrdered,
                                  actorName: 'Ulusal Komuta Merkezi',
                                  actorRole: 'ministry',
                                  targetId: shipment.id,
                                  detail:
                                      '${rec.fromProvince} → ${rec.toProvince} (${rec.bloodGroup}, ${rec.units} Ünite ${rec.componentType})',
                                );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppTheme.successGreen,
                                content: Text(
                                  'Sevkiyat Emri Verildi (${shipment.id}): ${rec.fromProvince} → ${rec.toProvince}',
                                ),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryRed,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(48, 40),
                        ),
                        icon: const Icon(Icons.local_shipping_outlined, size: 16),
                        label: const Text('Sevkiyat Emri Ver'),
                      ),
                  ],
                ),
              ),

            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // 2. BÖLÜM: Afet / Kırmızı Alarm Modu (Simülasyon)
            Container(
              key: const Key('disaster_red_alert_simulation_box'),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: disaster != null
                    ? const Color(0xFFFEF2F2)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: disaster != null
                      ? AppTheme.primaryRed
                      : const Color(0xFFE2E8F0),
                  width: disaster != null ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppTheme.primaryRed,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Afet / Kırmızı Alarm Modu (Simülasyon)',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ),
                      if (disaster != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryRed,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            'KIRMIZI ALARM AKTİF',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Hedef ili seçerek toplu acil bağış çağrısını ve komşu illerden otomatik kan mobilizasyonunu başlatın.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.slateMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SearchableProvinceField(
                    key: const Key('disaster_province_selector'),
                    value: _selectedDisasterProvince,
                    labelText: 'Afet / Kırmızı Alarm İli Seçin',
                    includeNationalOption: false,
                    isDense: true,
                    onChanged: (v) =>
                        setState(() => _selectedDisasterProvince = v),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        key: const Key('disaster_red_alert_start_btn'),
                        onPressed: () {
                          final record =
                              notifier.triggerDisasterRedAlertMobilization(
                            _selectedDisasterProvince,
                          );
                          ref.read(crisisModeProvider.notifier).activate(
                                affectedRegion:
                                    '$_selectedDisasterProvince (Kırmızı Alarm)',
                                announcement:
                                    '$_selectedDisasterProvince için Afet / Kırmızı Alarm devrede! Komşu illerden (${record.mobilizedProvinces.join(", ")}) acil kan mobilizasyonu ve toplu bağış çağrısı başlatıldı.',
                                priorityBloodGroups: const ['0-', '0+', 'A-'],
                              );
                          ref.read(auditLogProvider.notifier).record(
                                action:
                                    AuditAction.disasterMobilizationTriggered,
                                actorName: 'Ulusal Komuta Merkezi',
                                actorRole: 'ministry',
                                targetId: _selectedDisasterProvince,
                                detail:
                                    'Komşu iller: ${record.mobilizedProvinces.join(", ")} • Toplam ${record.totalMobilizedUnits} Ünite mobilizasyon',
                              );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppTheme.primaryRed,
                              content: Text(
                                '$_selectedDisasterProvince için Kırmızı Alarm & komşu il mobilizasyonu (${record.totalMobilizedUnits} ünite) başlatıldı.',
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryRed,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(48, 44),
                        ),
                        icon: const Icon(Icons.campaign_rounded, size: 18),
                        label: const Text(
                          'Kırmızı Alarm & Komşu İl Mobilizasyonu Başlat',
                        ),
                      ),
                      if (disaster != null)
                        OutlinedButton.icon(
                          key: const Key('disaster_red_alert_stop_btn'),
                          onPressed: () {
                            notifier.clearDisasterRedAlertMobilization();
                            ref.read(crisisModeProvider.notifier).deactivate();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.darkNavy,
                            minimumSize: const Size(48, 44),
                          ),
                          icon: const Icon(Icons.stop_circle_outlined, size: 17),
                          label: const Text('Alarmı Sonlandır'),
                        ),
                    ],
                  ),
                  if (disaster != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      key: const Key('disaster_active_summary_banner'),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.primaryRed.withOpacity(0.35),
                        ),
                      ),
                      child: Text(
                        'Aktif Mobilizasyon: ${disaster.targetProvince} • '
                        'Sevk Eden Komşu İller: ${disaster.mobilizedProvinces.join(", ")} • '
                        'Toplam ${disaster.totalMobilizedUnits} Ünite yola çıkarıldı.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryRedDark,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // 3. BÖLÜM: Aktif Soğuk Zincir Sevkiyatları
            Row(
              children: [
                const Icon(
                  Icons.ac_unit_rounded,
                  size: 19,
                  color: Color(0xFF0284C7),
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Aktif Soğuk Zincir Sevkiyatları',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                ),
                Text(
                  '${state.activeColdChainShipments.length} Aktif Sevkiyat',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.slateMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final shp in state.activeColdChainShipments)
              Container(
                key: Key('cold_chain_shipment_${shp.id}'),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: shp.isTempNormal
                      ? const Color(0xFFF8FAFC)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: shp.isTempNormal
                        ? const Color(0xFFE2E8F0)
                        : AppTheme.primaryRed.withOpacity(0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          shp.isDisasterMobilization
                              ? Icons.emergency_share_outlined
                              : Icons.local_shipping_outlined,
                          size: 17,
                          color: shp.isDisasterMobilization
                              ? AppTheme.primaryRed
                              : AppTheme.darkNavy,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${shp.fromProvince} → ${shp.toProvince}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkNavy,
                            ),
                          ),
                        ),
                        Container(
                          key: Key('shipment_temp_badge_${shp.id}'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: shp.isTempNormal
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFFDECEE),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: shp.isTempNormal
                                  ? AppTheme.successGreen.withOpacity(0.4)
                                  : AppTheme.primaryRed.withOpacity(0.5),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                shp.isTempNormal
                                    ? Icons.thermostat_outlined
                                    : Icons.warning_amber_rounded,
                                size: 13,
                                color: shp.isTempNormal
                                    ? AppTheme.successGreen
                                    : AppTheme.primaryRed,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '+${shp.temperatureC.toStringAsFixed(1)}°C • ${shp.isTempNormal ? "Normal" : "Uyarı"}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: shp.isTempNormal
                                      ? AppTheme.successGreen
                                      : AppTheme.primaryRedDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${shp.bloodGroup} • ${shp.units} Ünite ${shp.componentType}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                        Text(
                          'Tahmini Varış: ${shp.etaText}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryRedDark,
                          ),
                        ),
                        Text(
                          '${shp.id} • ${shp.carrierLabel}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.slateMuted,
                          ),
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
