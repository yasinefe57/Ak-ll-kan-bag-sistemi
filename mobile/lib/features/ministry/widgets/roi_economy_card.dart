import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../services/roi_economy_service.dart';

/// Bakanlık ve Hastane panellerinde ortak kullanılan
/// Ekonomik Etki & Fire Tasarrufu (ROI) kartı.
class RoiEconomyCard extends StatelessWidget {
  const RoiEconomyCard({
    super.key,
    required this.summary,
  });

  final RoiEconomySummary summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('roi_economy_card'),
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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.savings_outlined,
                    color: AppTheme.successGreen,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ekonomik Etki & Fire Tasarrufu (ROI)',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        summary.scopeLabel,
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
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '-%${summary.wasteReductionPercent.toStringAsFixed(1)} Fire',
                    style: const TextStyle(
                      color: AppTheme.successGreen,
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _metricBox(
                  label: 'Yıllık Kamu Tasarrufu',
                  value: RoiEconomyService.formatTl(summary.annualSavedTl),
                  highlight: true,
                ),
                _metricBox(
                  label: 'Kurtarılan Toplam Ünite',
                  value: '${summary.totalSavedUnits} Ünite',
                ),
                _metricBox(
                  label: 'FEFO ile Kurtarılan',
                  value: '${summary.fefoSavedUnits} Ünite',
                ),
                _metricBox(
                  label: 'Takas ile Kurtarılan',
                  value: '${summary.exchangeSavedUnits} Ünite',
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Son 6 Ay Fire Tasarrufu Trendi (Ünite & TL)',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 118,
              width: double.infinity,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _RoiBarTrendPainter(summary.monthlyTrend),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final pt in summary.monthlyTrend)
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          pt.monthLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                        Text(
                          '${pt.savedUnits} ü',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppTheme.darkNavy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Simülasyon birim maliyeti: ${RoiEconomyService.formatTl(summary.unitCostTl)} / ünite (FEFO + Hastaneler Arası Takas)',
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.slateMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricBox({
    required String label,
    required String value,
    bool highlight = false,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 145),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: highlight
            ? AppTheme.primaryRed.withOpacity(0.06)
            : const Color(0xFFF8F5F7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight
              ? AppTheme.primaryRed.withOpacity(0.25)
              : const Color(0xFFE7DCE0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.slateMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: highlight ? AppTheme.primaryRedDark : AppTheme.darkNavy,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoiBarTrendPainter extends CustomPainter {
  _RoiBarTrendPainter(this.points);

  final List<RoiMonthlyPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final maxUnits = points
        .map((p) => p.savedUnits)
        .reduce((a, b) => a > b ? a : b)
        .clamp(1, 1000000);

    final gridPaint = Paint()
      ..color = const Color(0xFFEAE2E6)
      ..strokeWidth = 1;

    for (var i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotW = size.width / points.length;
    final barW = (slotW * 0.48).clamp(14.0, 34.0);

    for (var i = 0; i < points.length; i++) {
      final ratio = points[i].savedUnits / maxUnits;
      final barH = (size.height - 12) * ratio;
      final left = i * slotW + (slotW - barW) / 2;
      final top = size.height - barH;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, barW, barH),
        const Radius.circular(6),
      );
      final paint = Paint()
        ..color = i == points.length - 1
            ? AppTheme.primaryRed
            : AppTheme.successGreen.withOpacity(0.82);
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RoiBarTrendPainter oldDelegate) =>
      oldDelegate.points != points;
}
