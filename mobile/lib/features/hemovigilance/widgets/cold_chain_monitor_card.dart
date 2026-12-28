import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/cold_chain_models.dart';
import '../providers/cold_chain_provider.dart';

/// CustomPainter tabanlı, hafif ve bağımlılıksız Soğuk Zincir Sıcaklık Takip Grafiği.
/// 2.0°C – 6.0°C hedef aralığını yeşil bantla, eşik dışındaki noktaları kırmızıyla vurgular.
class ColdChainChartPainter extends CustomPainter {
  ColdChainChartPainter({
    required this.samples,
    this.minSafeC = 2.0,
    this.maxSafeC = 6.0,
  });

  final List<ColdChainSample> samples;
  final double minSafeC;
  final double maxSafeC;

  @override
  void paint(Canvas canvas, Size size) {
    const double minAxis = 0.0;
    const double maxAxis = 10.0;
    const double leftPad = 34.0;
    const double rightPad = 12.0;
    const double topPad = 10.0;
    const double bottomPad = 18.0;

    final chartWidth = math.max(1.0, size.width - leftPad - rightPad);
    final chartHeight = math.max(1.0, size.height - topPad - bottomPad);

    double yForTemp(double temp) {
      final clamped = temp.clamp(minAxis, maxAxis);
      final ratio = (clamped - minAxis) / (maxAxis - minAxis);
      return topPad + chartHeight * (1.0 - ratio);
    }

    // 2.0 - 6.0°C güvenli yeşil bant
    final safeTop = yForTemp(maxSafeC);
    final safeBottom = yForTemp(minSafeC);
    final safeBandPaint = Paint()..color = const Color(0x2215803D);
    canvas.drawRect(
      Rect.fromLTRB(leftPad, safeTop, leftPad + chartWidth, safeBottom),
      safeBandPaint,
    );

    // Yatay kılavuz ve eşik çizgileri
    final gridPaint = Paint()
      ..color = const Color(0xFFEAE4EA)
      ..strokeWidth = 1;
    final thresholdPaint = Paint()
      ..color = const Color(0xFF15803D)
      ..strokeWidth = 1.4;

    for (final temp in const [0.0, 2.0, 6.0, 10.0]) {
      final y = yForTemp(temp);
      final isThreshold = temp == minSafeC || temp == maxSafeC;
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartWidth, y),
        isThreshold ? thresholdPaint : gridPaint,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '${temp.toInt()}°C',
          style: TextStyle(
            fontSize: 10,
            fontWeight: isThreshold ? FontWeight.w800 : FontWeight.w500,
            color: isThreshold ? AppTheme.successGreen : AppTheme.slateMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    if (samples.isEmpty) return;

    final points = <Offset>[];
    final stepX =
        samples.length > 1 ? chartWidth / (samples.length - 1) : chartWidth / 2;
    for (var i = 0; i < samples.length; i++) {
      final x = samples.length == 1 ? leftPad + chartWidth / 2 : leftPad + i * stepX;
      points.add(Offset(x, yForTemp(samples[i].temperatureC)));
    }

    // Sıcaklık çizgisi
    final lastOut = !samples.last.isWithinSafeRange(minC: minSafeC, maxC: maxSafeC);
    final linePaint = Paint()
      ..color = lastOut ? AppTheme.primaryRed : AppTheme.darkNavy
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, linePaint);

    // Noktalar
    for (var i = 0; i < points.length; i++) {
      final ok = samples[i].isWithinSafeRange(minC: minSafeC, maxC: maxSafeC);
      final fillPaint = Paint()
        ..color = ok ? AppTheme.successGreen : AppTheme.primaryRed;
      canvas.drawCircle(points[i], ok ? 3.8 : 5.2, fillPaint);
      canvas.drawCircle(
        points[i],
        ok ? 1.8 : 2.2,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant ColdChainChartPainter oldDelegate) {
    return oldDelegate.samples != samples ||
        oldDelegate.minSafeC != minSafeC ||
        oldDelegate.maxSafeC != maxSafeC;
  }
}

/// Hastane Portalı ve Ulusal Komuta Merkezi için Soğuk Zincir Sıcaklık Takip
/// & İhlal Alarmı paneli.
class ColdChainMonitorCard extends ConsumerWidget {
  const ColdChainMonitorCard({
    super.key,
    required this.portalLabel,
  });

  final String portalLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(coldChainProvider);
    final activeAlerts = state.activeAlerts;

    return Card(
      key: const Key('cold_chain_monitor_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.thermostat_outlined, color: AppTheme.primaryRed),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Soğuk Zincir Sıcaklık Takibi (2–6°C)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      Text(
                        '$portalLabel • Eritrosit Süspansiyonu Transfer Telemetrisi',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (state.activeBreachCount > 0
                            ? AppTheme.primaryRed
                            : AppTheme.successGreen)
                        .withOpacity(0.14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    state.activeBreachCount > 0
                        ? '${state.activeBreachCount} İhlal Alarmı'
                        : 'Tümü Güvenli',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: state.activeBreachCount > 0
                          ? AppTheme.primaryRed
                          : AppTheme.successGreen,
                    ),
                  ),
                ),
              ],
            ),
            if (activeAlerts.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final alert in activeAlerts.take(2))
                Container(
                  key: Key('cold_chain_breach_banner_${alert.unitId}'),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.primaryRed, width: 1.5),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppTheme.primaryRed,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'KRİTİK SOĞUK ZİNCİR İHLAL ALARMI',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12.5,
                                color: AppTheme.primaryRedDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              alert.message,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.darkNavy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 12),
            for (final unit in state.units) ...[
              _ColdChainUnitTile(unit: unit),
              if (unit != state.units.last) const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _ColdChainUnitTile extends ConsumerWidget {
  const _ColdChainUnitTile({required this.unit});

  final ColdChainTransferUnit unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breached = unit.isCurrentlyBreached;
    final badgeColor = breached ? AppTheme.primaryRed : AppTheme.successGreen;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: breached ? const Color(0xFFFFF7F8) : const Color(0xFFFAF8FA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: breached ? AppTheme.primaryRed : AppTheme.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFFDECEE),
                child: Text(
                  unit.bloodGroup,
                  style: const TextStyle(
                    color: AppTheme.primaryRed,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${unit.unitBarcode} • ${unit.destinationHospital}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      '${unit.componentName} • Araç: ${unit.vehicleCode}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${unit.currentTempC.toStringAsFixed(1)}°C',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 112,
            width: double.infinity,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: ColdChainChartPainter(
                  samples: unit.samples,
                  minSafeC: unit.minSafeC,
                  maxSafeC: unit.maxSafeC,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                unit.statusLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: badgeColor,
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    key: Key('cold_chain_sim_high_${unit.id}'),
                    onPressed: () {
                      ref
                          .read(coldChainProvider.notifier)
                          .simulateBreach(unit.id, highTemp: true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppTheme.primaryRedDark,
                          content: Text(
                            '${unit.unitBarcode} için 7.4°C ihlal alarmı üretildi ve Audit Log\'a yazıldı.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.thermostat, size: 16),
                    label: const Text('İhlal Simüle Et (7.4°C)'),
                  ),
                  if (breached)
                    ElevatedButton.icon(
                      key: Key('cold_chain_stabilize_${unit.id}'),
                      onPressed: () {
                        ref
                            .read(coldChainProvider.notifier)
                            .stabilizeUnit(unit.id);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.successGreen,
                      ),
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Stabilize Et (4.0°C)'),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
