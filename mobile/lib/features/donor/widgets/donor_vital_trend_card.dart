import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../services/donor_vital_trend_service.dart';

/// Donör Hemoglobin, Tansiyon ve Nabız Trend Analizi kartı (`CustomPainter` grafik).
class DonorVitalTrendCard extends StatelessWidget {
  const DonorVitalTrendCard({
    super.key,
    this.readings,
  });

  final List<DonorVitalReading>? readings;

  static List<DonorVitalReading> defaultReadings() {
    final now = DateTime.now();
    return [
      DonorVitalReading(
        date: now.subtract(const Duration(days: 270)),
        hemoglobinGdL: 14.3,
        systolicMmHg: 120,
        diastolicMmHg: 78,
        pulseBpm: 72,
      ),
      DonorVitalReading(
        date: now.subtract(const Duration(days: 180)),
        hemoglobinGdL: 13.7,
        systolicMmHg: 118,
        diastolicMmHg: 76,
        pulseBpm: 74,
      ),
      DonorVitalReading(
        date: now.subtract(const Duration(days: 90)),
        hemoglobinGdL: 13.1,
        systolicMmHg: 116,
        diastolicMmHg: 75,
        pulseBpm: 76,
      ),
      DonorVitalReading(
        date: now.subtract(const Duration(days: 12)),
        hemoglobinGdL: 12.6,
        systolicMmHg: 115,
        diastolicMmHg: 74,
        pulseBpm: 78,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final data = readings ?? defaultReadings();
    final summary = DonorVitalTrendAnalyzer.analyze(data);
    final latest = data.last;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.monitor_heart_outlined, color: AppTheme.primaryRed),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sağlık & Hemoglobin Trend Analizi',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 110,
              width: double.infinity,
              child: RepaintBoundary(
                child: CustomPaint(
                  key: const Key('donor_hb_trend_chart'),
                  painter: _HbTrendChartPainter(readings: data),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _VitalChip(
                  label: 'Hemoglobin',
                  value: '${latest.hemoglobinGdL.toStringAsFixed(1)} g/dL',
                ),
                const SizedBox(width: 8),
                _VitalChip(
                  label: 'Tansiyon',
                  value: '${latest.systolicMmHg}/${latest.diastolicMmHg}',
                ),
                const SizedBox(width: 8),
                _VitalChip(
                  label: 'Nabız',
                  value: '${latest.pulseBpm} bpm',
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              key: const Key('donor_vital_guidance_box'),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: summary.hasDeclineWarning
                    ? const Color(0xFFFFFBEB)
                    : const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: summary.hasDeclineWarning
                      ? AppTheme.warningAmber
                      : AppTheme.successGreen,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    summary.hasDeclineWarning
                        ? Icons.info_outline
                        : Icons.check_circle_outline,
                    size: 18,
                    color: summary.hasDeclineWarning
                        ? AppTheme.warningAmber
                        : AppTheme.successGreen,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      summary.guidanceMessage,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.darkNavy,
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

class _VitalChip extends StatelessWidget {
  const _VitalChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF9F6F8),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE6DDE2)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                color: AppTheme.darkNavy,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppTheme.slateMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _HbTrendChartPainter extends CustomPainter {
  _HbTrendChartPainter({required this.readings});

  final List<DonorVitalReading> readings;

  @override
  void paint(Canvas canvas, Size size) {
    if (readings.isEmpty) return;

    const minHb = 11.5;
    const maxHb = 16.0;
    final thresholdY = size.height *
        (1 - (DonorVitalTrendAnalyzer.lowerThresholdGdL - minHb) / (maxHb - minHb));

    final thresholdPaint = Paint()
      ..color = AppTheme.warningAmber.withValues(alpha: 0.7)
      ..strokeWidth = 1.5;
    canvas.drawLine(
      Offset(0, thresholdY),
      Offset(size.width, thresholdY),
      thresholdPaint,
    );

    final linePaint = Paint()
      ..color = AppTheme.primaryRed
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()..color = AppTheme.primaryRedDark;

    final path = Path();
    for (var i = 0; i < readings.length; i++) {
      final x = readings.length == 1
          ? size.width / 2
          : (i / (readings.length - 1)) * (size.width - 20) + 10;
      final norm = ((readings[i].hemoglobinGdL - minHb) / (maxHb - minHb))
          .clamp(0.0, 1.0);
      final y = size.height * (1 - norm);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 4, dotPaint);
    }
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _HbTrendChartPainter oldDelegate) =>
      oldDelegate.readings != readings;
}
