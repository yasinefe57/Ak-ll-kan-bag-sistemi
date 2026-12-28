import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../services/epidemiology_radar_service.dart';

/// Komuta Merkezi Halk Sağlığı Epidemiyolojik Erken Uyarı Radarı.
class EpidemiologyRadarCard extends StatefulWidget {
  const EpidemiologyRadarCard({super.key});

  @override
  State<EpidemiologyRadarCard> createState() => _EpidemiologyRadarCardState();
}

class _EpidemiologyRadarCardState extends State<EpidemiologyRadarCard> {
  PathogenType _filter = PathogenType.all;
  bool _simulateSpike = false;

  Color _riskColor(EpidemiologyRiskLevel level) {
    switch (level) {
      case EpidemiologyRiskLevel.earlyWarning:
        return AppTheme.primaryRed;
      case EpidemiologyRiskLevel.watch:
        return AppTheme.warningAmber;
      case EpidemiologyRiskLevel.normal:
        return AppTheme.successGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final alerts = EpidemiologyRadarService.evaluate(
      filter: _filter,
      simulateSpike: _simulateSpike,
    );

    return Card(
      key: const Key('epidemiology_radar_card'),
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
                    color: AppTheme.primaryRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.radar_rounded,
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
                        'Halk Sağlığı Epidemiyolojik Erken Uyarı Radarı',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Donör kimlikleri %100 anonimleştirilmiş bölgesel NAT/ELISA tarama trendi',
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
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final p in PathogenType.values)
                  ChoiceChip(
                    key: Key('epi_filter_${p.name}'),
                    label: Text(p.label),
                    selected: _filter == p,
                    selectedColor: AppTheme.primaryRed,
                    labelStyle: TextStyle(
                      color: _filter == p ? Colors.white : AppTheme.darkNavy,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _filter = p),
                  ),
                OutlinedButton.icon(
                  key: const Key('epi_simulate_spike_btn'),
                  onPressed: () =>
                      setState(() => _simulateSpike = !_simulateSpike),
                  icon: Icon(
                    _simulateSpike
                        ? Icons.restart_alt_rounded
                        : Icons.trending_up_rounded,
                    size: 18,
                  ),
                  label: Text(
                    _simulateSpike
                        ? 'Normal Eşiklere Dön'
                        : 'Bölgesel Artış Simüle Et',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final item in alerts)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _riskColor(item.riskLevel).withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _riskColor(item.riskLevel).withOpacity(0.32),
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
                            color: _riskColor(item.riskLevel),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${item.pathogen.label} • ${item.riskLevel.label}',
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
                            '${item.province} (${item.district})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Text(
                          'z=${item.zScore.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: _riskColor(item.riskLevel),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Bazal Oran: %${item.baselineRatePercent.toStringAsFixed(2)}  →  Güncel: %${item.currentRatePercent.toStringAsFixed(2)} (+%${item.deltaPercent.toStringAsFixed(2)}) • Bölge Kodu: ${item.regionCode}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 36,
                      width: double.infinity,
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _EpidemiologySparklinePainter(
                            values: item.weeklyTrend,
                            color: _riskColor(item.riskLevel),
                          ),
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

class _EpidemiologySparklinePainter extends CustomPainter {
  const _EpidemiologySparklinePainter({
    required this.values,
    required this.color,
  });

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minVal = values.reduce((a, b) => a < b ? a : b);
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final span = (maxVal - minVal).abs() < 0.0001 ? 1.0 : (maxVal - minVal);

    final path = Path();
    final stepX = size.width / (values.length - 1);
    for (var i = 0; i < values.length; i++) {
      final x = i * stepX;
      final norm = (values[i] - minVal) / span;
      final y = size.height - 6 - (norm * (size.height - 12));
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _EpidemiologySparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
