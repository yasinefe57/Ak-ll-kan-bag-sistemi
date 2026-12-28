import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/blood_bank_models.dart';
import '../services/stock_forecast_service.dart';

/// Harici grafik kütüphanesi gerektirmeden Web ve Android APK'da yüksek performanslı
/// çalışan 7–14 Günlük Yapay Zeka Stok Tükenme Tahmini kartı ve CustomPainter grafiği.
class StockForecastSection extends StatefulWidget {
  const StockForecastSection({
    super.key,
    required this.stocks,
    this.initialBloodGroup = '0-',
    this.actorRole = 'ministry',
  });

  final List<BloodStockItem> stocks;
  final String initialBloodGroup;

  /// RBAC koruması: yalnızca MINISTRY (`ministry` / `admin`) rolüne görünür.
  final String actorRole;

  bool get isMinistryAuthorized {
    final normalized = actorRole.trim().toLowerCase();
    return normalized == 'ministry' || normalized == 'admin';
  }

  @override
  State<StockForecastSection> createState() => _StockForecastSectionState();
}

class _StockForecastSectionState extends State<StockForecastSection> {
  int _horizonDays = 7;
  late String _selectedBloodGroup;
  StockForecastRegion _region = StockForecastRegion.marmara;
  StockForecastSeason _season = StockForecastSeason.standard;

  @override
  void initState() {
    super.initState();
    _selectedBloodGroup = widget.initialBloodGroup;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isMinistryAuthorized) {
      return const SizedBox.shrink();
    }

    final forecasts = StockForecastService.forecastAll(
      widget.stocks,
      horizonDays: _horizonDays,
      region: _region,
      season: _season,
    );
    final alerts = StockForecastService.criticalAlerts(forecasts);
    final selected = forecasts.firstWhere(
      (f) => f.bloodGroup == _selectedBloodGroup,
      orElse: () => forecasts.first,
    );

    final accentColor = selected.daysUntilCritical == 0
        ? AppTheme.primaryRed
        : selected.daysUntilCritical != null
            ? AppTheme.warningAmber
            : AppTheme.successGreen;

    return Card(
      key: const Key('ministry_ai_stock_forecast_section'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Başlık + 7G / 14G geçişi
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.auto_graph_rounded,
                    color: AppTheme.primaryRed,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Stok Tükenme Tahmini',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Bölgesel ve mevsimsel tüketim projeksiyonu',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment<int>(value: 7, label: Text('7G')),
                    ButtonSegment<int>(value: 14, label: Text('14G')),
                  ],
                  selected: {_horizonDays},
                  onSelectionChanged: (values) {
                    if (values.isNotEmpty) {
                      setState(() => _horizonDays = values.first);
                    }
                  },
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Bölge & Mevsim filtre satırı
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _CompactDropdown<StockForecastRegion>(
                  icon: Icons.public_outlined,
                  value: _region,
                  items: StockForecastRegion.values,
                  labelOf: (r) => r.label,
                  onChanged: (val) => setState(() => _region = val),
                ),
                _CompactDropdown<StockForecastSeason>(
                  icon: Icons.calendar_month_outlined,
                  value: _season,
                  items: StockForecastSeason.values,
                  labelOf: (s) => s.label,
                  onChanged: (val) => setState(() => _season = val),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Kan grubu seçici chipler
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final f in forecasts)
                  ChoiceChip(
                    label: Text(
                      f.bloodGroup,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: _selectedBloodGroup == f.bloodGroup
                            ? Colors.white
                            : (f.isCriticalAlert
                                ? AppTheme.primaryRed
                                : AppTheme.darkNavy),
                      ),
                    ),
                    selected: _selectedBloodGroup == f.bloodGroup,
                    selectedColor: AppTheme.primaryRed,
                    onSelected: (_) =>
                        setState(() => _selectedBloodGroup = f.bloodGroup),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Seçili grup özet banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accentColor.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    selected.isCriticalAlert
                        ? Icons.warning_amber_rounded
                        : Icons.verified_outlined,
                    color: accentColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selected.warningMessage,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Günlük net değişim: -%${selected.dailyNetDrainPercent.toStringAsFixed(1)} • $_horizonDays. gün öngörüsü: %${selected.endFillPercent.round()}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // CustomPainter Çizgi Grafiği
            SizedBox(
              height: 188,
              width: double.infinity,
              child: StockForecastLineChart(
                forecast: selected,
                lineColor: accentColor,
              ),
            ),
            const SizedBox(height: 14),

            // Kritik Azalma Uyarıları Kartları
            if (alerts.isNotEmpty) ...[
              Row(
                children: [
                  const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                    color: AppTheme.primaryRed,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Kritik Azalma Uyarıları (${alerts.length} Grup)',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final alert in alerts.take(4))
                    InkWell(
                      onTap: () => setState(
                        () => _selectedBloodGroup = alert.bloodGroup,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: alert.daysUntilCritical == 0
                              ? const Color(0xFFFDECEE)
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: alert.daysUntilCritical == 0
                                ? AppTheme.primaryRed.withOpacity(0.35)
                                : AppTheme.warningAmber.withOpacity(0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              alert.bloodGroup,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: alert.daysUntilCritical == 0
                                    ? AppTheme.primaryRed
                                    : AppTheme.warningAmber,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              alert.daysUntilCritical == 0
                                  ? 'Kritik (%${alert.currentFillPercent})'
                                  : '${alert.daysUntilCritical} gün içinde kritik',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.darkNavy,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompactDropdown<T> extends StatelessWidget {
  const _CompactDropdown({
    required this.icon,
    required this.value,
    required this.items,
    required this.labelOf,
    required this.onChanged,
  });

  final IconData icon;
  final T value;
  final List<T> items;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          icon: const Icon(Icons.expand_more, size: 18),
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.darkNavy,
          ),
          items: [
            for (final item in items)
              DropdownMenuItem<T>(
                value: item,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 15, color: AppTheme.slateMuted),
                    const SizedBox(width: 6),
                    Text(labelOf(item)),
                  ],
                ),
              ),
          ],
          onChanged: (next) {
            if (next != null) onChanged(next);
          },
        ),
      ),
    );
  }
}

/// Saf Flutter CustomPainter tabanlı 7–14 günlük stok tahmin çizgi grafiği.
class StockForecastLineChart extends StatelessWidget {
  const StockForecastLineChart({
    super.key,
    required this.forecast,
    required this.lineColor,
  });

  final BloodStockForecast forecast;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          '${forecast.bloodGroup} kan grubu ${forecast.horizonDays} günlük stok tahmin grafiği',
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _StockForecastChartPainter(
            forecast: forecast,
            lineColor: lineColor,
          ),
        ),
      ),
    );
  }
}

class _StockForecastChartPainter extends CustomPainter {
  _StockForecastChartPainter({
    required this.forecast,
    required this.lineColor,
  });

  final BloodStockForecast forecast;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 36.0;
    const rightPad = 14.0;
    const topPad = 12.0;
    const bottomPad = 26.0;

    final chartWidth = math.max(10.0, size.width - leftPad - rightPad);
    final chartHeight = math.max(10.0, size.height - topPad - bottomPad);

    double yForPercent(double percent) {
      final normalized = (percent.clamp(0.0, 100.0)) / 100.0;
      return topPad + chartHeight * (1.0 - normalized);
    }

    // Yatay kılavuz çizgileri ve Y ekseni etiketleri
    final gridPaint = Paint()
      ..color = AppTheme.borderLight
      ..strokeWidth = 1;

    for (final pct in const [0, 50, 100]) {
      final y = yForPercent(pct.toDouble());
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartWidth, y),
        gridPaint,
      );
      _drawText(
        canvas,
        '%$pct',
        Offset(2, y - 6),
        const TextStyle(
          fontSize: 10,
          color: AppTheme.slateMuted,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    // %28 Kritik eşik kesikli çizgisi
    final thresholdY = yForPercent(StockForecastService.criticalThresholdPercent);
    final thresholdPaint = Paint()
      ..color = AppTheme.primaryRed.withOpacity(0.65)
      ..strokeWidth = 1.4;
    const dashWidth = 6.0;
    const dashGap = 4.0;
    var x = leftPad;
    while (x < leftPad + chartWidth) {
      final endX = math.min(x + dashWidth, leftPad + chartWidth);
      canvas.drawLine(Offset(x, thresholdY), Offset(endX, thresholdY), thresholdPaint);
      x += dashWidth + dashGap;
    }
    _drawText(
      canvas,
      'Kritik %28',
      Offset(leftPad + chartWidth - 56, thresholdY - 14),
      const TextStyle(
        fontSize: 10,
        color: AppTheme.primaryRed,
        fontWeight: FontWeight.w700,
      ),
    );

    final points = forecast.points;
    if (points.length < 2) return;

    final stepX = chartWidth / (points.length - 1);
    final offsets = <Offset>[
      for (var i = 0; i < points.length; i++)
        Offset(
          leftPad + i * stepX,
          yForPercent(points[i].predictedFillPercent),
        ),
    ];

    // Alan dolgusu
    final fillPath = Path()..moveTo(offsets.first.dx, topPad + chartHeight);
    for (final pt in offsets) {
      fillPath.lineTo(pt.dx, pt.dy);
    }
    fillPath
      ..lineTo(offsets.last.dx, topPad + chartHeight)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withOpacity(0.24),
          lineColor.withOpacity(0.02),
        ],
      ).createShader(Rect.fromLTWH(leftPad, topPad, chartWidth, chartHeight));
    canvas.drawPath(fillPath, fillPaint);

    // Ana tahmin çizgisi
    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      linePath.lineTo(offsets[i].dx, offsets[i].dy);
    }
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    // Noktalar ve kritik geçiş vurgusu
    final dotFill = Paint()..color = Colors.white;
    final dotStroke = Paint()
      ..color = lineColor
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < offsets.length; i++) {
      final isCriticalPoint =
          forecast.daysUntilCritical != null && i == forecast.daysUntilCritical;
      if (isCriticalPoint) {
        canvas.drawCircle(
          offsets[i],
          6,
          Paint()..color = AppTheme.primaryRed.withOpacity(0.2),
        );
        canvas.drawCircle(
          offsets[i],
          3.8,
          Paint()..color = AppTheme.primaryRed,
        );
      } else if (i == 0 || i == offsets.length - 1 || i % 2 == 0) {
        canvas.drawCircle(offsets[i], 3.2, dotFill);
        canvas.drawCircle(offsets[i], 3.2, dotStroke);
      }
    }

    // X ekseni etiketleri (başlangıç, orta, bitiş)
    final labelIndices = <int>{0, points.length ~/ 2, points.length - 1};
    for (final idx in labelIndices) {
      final label = idx == 0
          ? 'Bugün'
          : '+${points[idx].dayOffset}G (${points[idx].dateLabel})';
      final dx = (offsets[idx].dx - 24)
          .clamp(leftPad, leftPad + chartWidth - 62);
      _drawText(
        canvas,
        label,
        Offset(dx, topPad + chartHeight + 8),
        const TextStyle(
          fontSize: 10,
          color: AppTheme.slateMuted,
          fontWeight: FontWeight.w600,
        ),
      );
    }
  }

  void _drawText(Canvas canvas, String text, Offset offset, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _StockForecastChartPainter oldDelegate) {
    return oldDelegate.forecast != forecast || oldDelegate.lineColor != lineColor;
  }
}
