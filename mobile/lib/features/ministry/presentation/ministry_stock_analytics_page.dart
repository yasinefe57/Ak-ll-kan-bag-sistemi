import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../blood_bank/models/blood_bank_models.dart';
import '../../blood_bank/providers/blood_bank_provider.dart';
import '../../blood_bank/services/stock_forecast_service.dart';
import '../../blood_bank/widgets/stock_forecast_chart.dart';
import '../models/ministry_models.dart';
import '../providers/ministry_provider.dart';
import '../providers/system_health_provider.dart';

enum _StockLevelFilter {
  all('Tümü'),
  critical('Kritik (≤ %28)'),
  low('Düşük (%29–55)'),
  sufficient('Yeterli (> %55)');

  const _StockLevelFilter(this.label);
  final String label;
}

class _RegionStockSummary {
  const _RegionStockSummary({
    required this.regionName,
    required this.averageFillPercent,
    required this.provinceCount,
    required this.activeHospitals,
    required this.dailyDonations,
    required this.criticalGroups,
    required this.provinces,
  });

  final String regionName;
  final int averageFillPercent;
  final int provinceCount;
  final int activeHospitals;
  final int dailyDonations;
  final List<String> criticalGroups;
  final List<ProvinceStockStatus> provinces;

  bool get isCritical => averageFillPercent <= 35;
  bool get isWarning => averageFillPercent > 35 && averageFillPercent <= 60;
}

/// Bakanlık / Ulusal Komuta (MINISTRY) rolüne özel operasyonel Ulusal Stok & AI Tahmin ekranı.
/// Bağışçıya özel buton, rehber veya kişisel kan grubu etiketi içermez.
class MinistryStockAnalyticsPage extends ConsumerStatefulWidget {
  const MinistryStockAnalyticsPage({
    super.key,
    this.onShowCenters,
    this.onShowEmergencyRequests,
    this.onOpenCommandCenter,
  });

  final VoidCallback? onShowCenters;
  final VoidCallback? onShowEmergencyRequests;
  final VoidCallback? onOpenCommandCenter;

  @override
  ConsumerState<MinistryStockAnalyticsPage> createState() =>
      _MinistryStockAnalyticsPageState();
}

class _MinistryStockAnalyticsPageState
    extends ConsumerState<MinistryStockAnalyticsPage> {
  _StockLevelFilter _levelFilter = _StockLevelFilter.all;
  String? _selectedRegionFilter;

  Color _levelColor(BloodStockLevel level) {
    switch (level) {
      case BloodStockLevel.critical:
        return AppTheme.primaryRed;
      case BloodStockLevel.low:
        return AppTheme.warningAmber;
      case BloodStockLevel.sufficient:
        return AppTheme.successGreen;
    }
  }

  Color _regionColor(_RegionStockSummary r) {
    if (r.isCritical) return AppTheme.primaryRed;
    if (r.isWarning) return AppTheme.warningAmber;
    return AppTheme.successGreen;
  }

  List<_RegionStockSummary> _buildRegionSummaries(
    List<ProvinceStockStatus> provinces,
  ) {
    final grouped = <String, List<ProvinceStockStatus>>{};
    for (final p in provinces) {
      grouped.putIfAbsent(p.region, () => []).add(p);
    }

    final summaries = <_RegionStockSummary>[];
    for (final entry in grouped.entries) {
      final list = entry.value;
      final avg = (list.fold<int>(0, (s, p) => s + p.fillPercent) / list.length)
          .round();
      final hospitals = list.fold<int>(0, (s, p) => s + p.activeHospitals);
      final donations = list.fold<int>(0, (s, p) => s + p.dailyDonations);
      final criticalSet = <String>{};
      for (final p in list) {
        criticalSet.addAll(p.criticalGroups);
      }
      summaries.add(
        _RegionStockSummary(
          regionName: entry.key,
          averageFillPercent: avg,
          provinceCount: list.length,
          activeHospitals: hospitals,
          dailyDonations: donations,
          criticalGroups: criticalSet.toList(),
          provinces: list,
        ),
      );
    }
    summaries
        .sort((a, b) => a.averageFillPercent.compareTo(b.averageFillPercent));
    return summaries;
  }

  bool _matchesFilter(BloodStockItem item) {
    switch (_levelFilter) {
      case _StockLevelFilter.all:
        return true;
      case _StockLevelFilter.critical:
        return item.level == BloodStockLevel.critical;
      case _StockLevelFilter.low:
        return item.level == BloodStockLevel.low;
      case _StockLevelFilter.sufficient:
        return item.level == BloodStockLevel.sufficient;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bloodState = ref.watch(bloodBankProvider);
    final ministryState = ref.watch(ministryCommandProvider);
    final kizilayOutage = ref.watch(isKizilayApiOutageProvider);
    final currentRole =
        ref.watch(authProvider.select((s) => s.user?.role ?? AuthRole.admin));
    final actorRole =
        currentRole.isMinistry ? 'ministry' : currentRole.apiValue;

    final stocks = bloodState.stocks;
    final filteredStocks = stocks.where(_matchesFilter).toList();
    final criticalStocks =
        stocks.where((s) => s.level == BloodStockLevel.critical).toList();
    final forecasts = StockForecastService.forecastAll(stocks, horizonDays: 7);
    final forecastByGroup = {
      for (final f in forecasts) f.bloodGroup: f,
    };

    final regionSummaries = _buildRegionSummaries(ministryState.provinces);
    final visibleRegions = _selectedRegionFilter == null
        ? regionSummaries
        : regionSummaries
            .where((r) => r.regionName == _selectedRegionFilter)
            .toList();

    return SingleChildScrollView(
      key: const Key('ministry_stock_analytics_page'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (kizilayOutage) ...[
            Container(
              key: const Key('kizilay_cache_mode_banner'),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.warningAmber),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.cached_rounded,
                    color: Color(0xFFB45309),
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Önbellek (Cache) Modu — Son senkronize veri gösteriliyor',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // 1. Operasyonel Üst Banner & Ulusal KPI Özeti
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1E293B), Color(0xFF5E0C1B)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0x33FF4D64),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.analytics_outlined,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ulusal Stok & AI Tahmin Merkezi',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '8 Kan Grubu Gerçek Stok Seviyeleri, Bölgesel Dağılım ve 7G/14G AI Projeksiyonu',
                            style: TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _kpiChip(
                      'Toplam Ulusal Stok',
                      '${bloodState.totalAvailableUnits} Ünite',
                    ),
                    _kpiChip(
                      'Ortalama Doluluk',
                      '%${bloodState.averageFillPercent}',
                    ),
                    _kpiChip(
                      'Kritik Eşik Altı',
                      '${bloodState.criticalCount} Grup (≤ %28)',
                      isAlert: bloodState.criticalCount > 0,
                    ),
                    _kpiChip(
                      'Günlük Toplam İhtiyaç',
                      '${bloodState.totalDailyNeedUnits} Ünite/gün',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      key: const Key('ministry_dispatch_replenishment_btn'),
                      onPressed: () {
                        final groups = criticalStocks
                            .map((e) => e.bloodGroup)
                            .join(', ');
                        ref
                            .read(ministryCommandProvider.notifier)
                            .sendRegionalAlert(
                              groups.isEmpty
                                  ? 'Ulusal Ağ'
                                  : 'Kritik Gruplar ($groups)',
                            );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppTheme.primaryRed,
                            content: Text(
                              'Kritik stoklu gruplar ($groups) için ulusal takviye ve bölge merkezi çağrısı iletildi.',
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.campaign_outlined, size: 18),
                      label: const Text('Acil Takviye Çağrısı Tetikle'),
                    ),
                    if (widget.onShowCenters != null)
                      OutlinedButton.icon(
                        onPressed: widget.onShowCenters,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0x88FFFFFF)),
                        ),
                        icon: const Icon(Icons.place_outlined, size: 18),
                        label: const Text('Bölge Kan Merkezleri'),
                      ),
                    if (widget.onShowEmergencyRequests != null)
                      OutlinedButton.icon(
                        onPressed: widget.onShowEmergencyRequests,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0x88FFFFFF)),
                        ),
                        icon: const Icon(Icons.emergency_outlined, size: 18),
                        label: const Text('Aktif Acil Talepler'),
                      ),
                  ],
                ),
              ],
            ),
          ),

          if (ministryState.lastAlertMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF3),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppTheme.successGreen,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      ministryState.lastAlertMessage!,
                      style: const TextStyle(
                        color: AppTheme.successGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),

          // 2. AI Stok Tükenme Tahmini (7G / 14G Grafik + Bölge/Mevsim Filtresi + Öneriler)
          StockForecastSection(
            stocks: stocks,
            actorRole: actorRole,
          ),

          const SizedBox(height: 22),

          // 3. Gerçek Stok Seviyeleri (8 Kan Grubu — Yüzde, Ünite, Eşik Uyarıları)
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gerçek Stok Seviyeleri (8 Kan Grubu)',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Ulusal merkezlerdeki anlık doluluk oranları, mevcut ünite sayıları ve kritik eşik (%28) durumu.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in _StockLevelFilter.values)
                ChoiceChip(
                  key: Key('ministry_stock_filter_${f.name}'),
                  label: Text(f.label),
                  selected: _levelFilter == f,
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: _levelFilter == f ? Colors.white : AppTheme.darkNavy,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _levelFilter = f),
                ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 980
                  ? 4
                  : box.maxWidth >= 600
                      ? 2
                      : 1;
              final itemWidth = (box.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final stock in filteredStocks)
                    _OperationalBloodStockCard(
                      key: Key('ministry_stock_card_${stock.bloodGroup}'),
                      width: itemWidth,
                      stock: stock,
                      forecast: forecastByGroup[stock.bloodGroup],
                      accentColor: _levelColor(stock.level),
                    ),
                ],
              );
            },
          ),

          const SizedBox(height: 24),

          // 4. Bölge Bazlı Stok Dağılımı
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bölge Bazlı Stok Dağılımı',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Bölge kan merkezlerinin ortalama doluluk oranı, aktif hastane yükü ve kritik grup dağılımı.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Tüm Bölgeler'),
                selected: _selectedRegionFilter == null,
                selectedColor: AppTheme.darkNavy,
                labelStyle: TextStyle(
                  color: _selectedRegionFilter == null
                      ? Colors.white
                      : AppTheme.darkNavy,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
                onSelected: (_) => setState(() => _selectedRegionFilter = null),
              ),
              for (final r in regionSummaries)
                ChoiceChip(
                  label: Text('${r.regionName} (%${r.averageFillPercent})'),
                  selected: _selectedRegionFilter == r.regionName,
                  selectedColor: _regionColor(r),
                  labelStyle: TextStyle(
                    color: _selectedRegionFilter == r.regionName
                        ? Colors.white
                        : AppTheme.darkNavy,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) =>
                      setState(() => _selectedRegionFilter = r.regionName),
                ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 900 ? 2 : 1;
              final itemWidth = (box.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final region in visibleRegions)
                    SizedBox(
                      width: itemWidth,
                      child: Card(
                        key: Key('ministry_region_card_${region.regionName}'),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.public_outlined,
                                    size: 18,
                                    color: _regionColor(region),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${region.regionName} Bölgesi',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.darkNavy,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          _regionColor(region).withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '%${region.averageFillPercent}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13.5,
                                        color: _regionColor(region),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${region.provinceCount} İl • ${region.activeHospitals} Hastane • ${region.dailyDonations} ünite/gün bağış',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.slateMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: region.averageFillPercent / 100.0,
                                  minHeight: 8,
                                  backgroundColor: AppTheme.borderLight,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _regionColor(region),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final p in region.provinces)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.backgroundLight,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: AppTheme.borderLight,
                                        ),
                                      ),
                                      child: Text(
                                        '${p.provinceName}: %${p.fillPercent}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.darkNavy,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (region.criticalGroups.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.warning_amber_rounded,
                                      size: 15,
                                      color: AppTheme.primaryRed,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        'Kritik Gruplar: ${region.criticalGroups.join(", ")}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.primaryRed,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        ref
                                            .read(ministryCommandProvider
                                                .notifier)
                                            .sendRegionalAlert(
                                                region.regionName);
                                      },
                                      child: const Text('Takviye Çağır'),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          // Pasif KVKK & Federe AI Koruması Bilgi Rozeti (Tek Satır)
          Container(
            key: const Key('ministry_stock_federated_kvkk_badge'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 16,
                  color: AppTheme.successGreen,
                ),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'KVKK & Federe AI Koruması Aktif',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpiChip(String label, String value, {bool isAlert = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: isAlert ? const Color(0x40FF2A44) : const Color(0x1FFFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isAlert ? const Color(0xFFFFB4BE) : const Color(0x2EFFFFFF),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _OperationalBloodStockCard extends StatelessWidget {
  const _OperationalBloodStockCard({
    super.key,
    required this.width,
    required this.stock,
    required this.forecast,
    required this.accentColor,
  });

  final double width;
  final BloodStockItem stock;
  final BloodStockForecast? forecast;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final isCritical = stock.level == BloodStockLevel.critical;
    return SizedBox(
      width: width,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isCritical
                ? AppTheme.primaryRed.withOpacity(0.55)
                : AppTheme.borderLight,
            width: isCritical ? 1.5 : 1.0,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: accentColor.withOpacity(0.12),
                    child: Text(
                      stock.bloodGroup,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: accentColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stock.level.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: accentColor,
                          ),
                        ),
                        Text(
                          '${stock.availableUnits} / ${stock.targetCapacityUnits} ünite',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '%${stock.fillPercent}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Doluluk çubuğu ve %28 kritik eşik işareti
              LayoutBuilder(
                builder: (context, c) {
                  final markerX = c.maxWidth *
                      (StockForecastService.criticalThresholdPercent / 100.0);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: (stock.fillPercent / 100.0).clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: AppTheme.borderLight,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(accentColor),
                        ),
                      ),
                      Positioned(
                        left: markerX.clamp(0.0, c.maxWidth - 2),
                        top: -2,
                        bottom: -2,
                        child: Container(
                          width: 2,
                          color: AppTheme.darkNavy.withOpacity(0.65),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Günlük ihtiyaç: ${stock.dailyNeedUnits} ünite',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (forecast != null)
                    Text(
                      '-%${forecast!.dailyNetDrainPercent.toStringAsFixed(1)}/gün',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                ],
              ),
              if (isCritical) ...[
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 14,
                        color: AppTheme.primaryRed,
                      ),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Kritik eşik altı (≤ %28)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                stock.note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.slateMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
