import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/data_sovereignty_badge.dart';
import '../models/ministry_models.dart';
import '../services/roi_economy_service.dart';

/// Bakan / Üst Yönetim Tek Ekran Özeti (Executive Dashboard).
/// Karmaşık tablolardan arındırılmış, tek bakışta karar destek özeti.
class ExecutiveDashboardView extends StatelessWidget {
  const ExecutiveDashboardView({
    super.key,
    required this.provinces,
    required this.roiSummary,
  });

  final List<ProvinceStockStatus> provinces;
  final RoiEconomySummary roiSummary;

  static const Map<String, int> _groupSufficiency = {
    '0-': 44,
    '0+': 68,
    'A-': 51,
    'A+': 74,
    'B-': 49,
    'B+': 79,
    'AB-': 58,
    'AB+': 86,
  };

  @override
  Widget build(BuildContext context) {
    final avgFill = provinces.isEmpty
        ? 58
        : (provinces.fold<int>(0, (s, p) => s + p.fillPercent) /
                provinces.length)
            .round();
    final stockDays = (avgFill / 11.5).clamp(1.0, 14.0);

    // 81 il ölçeklendirilmiş özet dağılım
    final criticalSample = provinces.where((p) => p.isCritical).length;
    final excessSample = provinces.where((p) => p.fillPercent >= 70).length;
    final scale = provinces.isEmpty ? 1.0 : 81.0 / provinces.length;
    final critical81 = (criticalSample * scale).round().clamp(1, 81);
    final excess81 = (excessSample * scale).round().clamp(1, 81 - critical81);
    final normal81 = (81 - critical81 - excess81).clamp(0, 81);

    return Column(
      key: const Key('executive_dashboard_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1) Ulusal Kan Yeterlilik Endeksi
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6B0B1D), Color(0xFF2B040C)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ULUSAL KAN YETERLİLİK ENDEKSİ',
                style: TextStyle(
                  color: Color(0xFFFFCBD4),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${stockDays.toStringAsFixed(1)} Günlük Stok',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'Ulusal Doluluk: %$avgFill',
                      style: const TextStyle(
                        color: Color(0xFFFFDDE2),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in _groupSufficiency.entries)
                    Container(
                      width: 74,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x22FFFFFF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          Text(
                            entry.key,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '%${entry.value}',
                            style: TextStyle(
                              color: entry.value < 50
                                  ? const Color(0xFFFFB4BE)
                                  : const Color(0xFFA7F3D0),
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2) 81 İl Özet Durumu
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE7DCE0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '81 İl Stok Durum Özeti',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: SizedBox(
                    height: 14,
                    child: Row(
                      children: [
                        Expanded(
                          flex: critical81,
                          child: Container(color: AppTheme.primaryRed),
                        ),
                        Expanded(
                          flex: normal81,
                          child: Container(color: AppTheme.warningAmber),
                        ),
                        Expanded(
                          flex: excess81,
                          child: Container(color: AppTheme.successGreen),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _provincePill('Kritik', '$critical81 İl', AppTheme.primaryRed),
                    _provincePill('Normal', '$normal81 İl', AppTheme.warningAmber),
                    _provincePill('Fazla', '$excess81 İl', AppTheme.successGreen),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 3) Yıllık Etki & Vatandaş Memnuniyeti (NPS)
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _execKpiCard(
              icon: Icons.favorite_rounded,
              label: 'Yıllık Kurtarılan Hayat',
              value: '42.850+',
              color: AppTheme.primaryRed,
            ),
            _execKpiCard(
              icon: Icons.savings_rounded,
              label: 'Yıllık Fire Tasarrufu',
              value: RoiEconomyService.formatTl(roiSummary.annualSavedTl),
              color: AppTheme.successGreen,
            ),
            _execKpiCard(
              icon: Icons.thumb_up_alt_rounded,
              label: 'Vatandaş / Donör NPS',
              value: '+78 (Mükemmel)',
              color: const Color(0xFF1D4ED8),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const DataSovereigntyBadge(),
      ],
    );
  }

  Widget _provincePill(String label, String count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '$label: $count',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _execKpiCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 165),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7DCE0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppTheme.slateMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
