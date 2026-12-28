import '../models/blood_bank_models.dart';

/// Türkiye'nin tam 7 coğrafi bölgesi için bölgesel tüketim yoğunluğu katsayısı.
enum StockForecastRegion {
  marmara('Marmara', 1.18),
  aegean('Ege', 1.04),
  mediterranean('Akdeniz', 1.10),
  centralAnatolia('İç Anadolu', 1.06),
  blackSea('Karadeniz', 0.99),
  easternAnatolia('Doğu Anadolu', 0.95),
  southeasternAnatolia('Güneydoğu Anadolu', 1.08);

  const StockForecastRegion(this.label, this.consumptionFactor);
  final String label;
  final double consumptionFactor;
}

/// Mevsimsel / dönemsel bağış ve tüketim katsayısı.
enum StockForecastSeason {
  standard('Standart Dönem', 1.00),
  winterOutbreak('Kış / Salgın Dönemi', 1.22),
  summerHoliday('Yaz / Tatil Dönemi', 1.15),
  ramadanHoliday('Ramazan / Bayram', 1.28);

  const StockForecastSeason(this.label, this.seasonalFactor);
  final String label;
  final double seasonalFactor;
}

/// Tahmin grafiğindeki tek bir gün noktası.
class StockForecastPoint {
  const StockForecastPoint({
    required this.dayOffset,
    required this.predictedFillPercent,
    required this.dateLabel,
  });

  final int dayOffset;
  final double predictedFillPercent;
  final String dateLabel;
}

/// Tek bir kan grubu için 7 veya 14 günlük yapay zeka stok projeksiyonu.
class BloodStockForecast {
  const BloodStockForecast({
    required this.bloodGroup,
    required this.currentFillPercent,
    required this.dailyNeedUnits,
    required this.dailyNetDrainPercent,
    required this.horizonDays,
    required this.points,
    required this.daysUntilCritical,
    required this.warningMessage,
    required this.isCriticalAlert,
  });

  final String bloodGroup;
  final int currentFillPercent;
  final int dailyNeedUnits;
  final double dailyNetDrainPercent;
  final int horizonDays;
  final List<StockForecastPoint> points;

  /// Kritik eşiğe (<= %28) düşüş günü. 0 ise halihazırda kritik; null ise ufuk boyunca güvenli.
  final int? daysUntilCritical;
  final String warningMessage;
  final bool isCriticalAlert;

  double get endFillPercent =>
      points.isEmpty ? currentFillPercent.toDouble() : points.last.predictedFillPercent;
}

/// Mevsimsel ve bölgesel tüketim katsayılarıyla 7–14 günlük stok tükenme tahmini motoru.
class StockForecastService {
  const StockForecastService._();

  static const double criticalThresholdPercent = 28.0;

  /// Kan grubu nadirliğine göre günlük doğal yenilenme (bağış girişi) telafi oranı.
  static const Map<String, double> _replenishmentEfficiency = {
    '0-': 0.56,
    'A-': 0.62,
    'B-': 0.64,
    'AB-': 0.60,
    '0+': 0.78,
    'A+': 0.80,
    'B+': 0.86,
    'AB+': 0.90,
  };

  /// Tek bir kan grubu için [horizonDays] (7 veya 14) günlük projeksiyon üretir.
  static BloodStockForecast forecastForStock(
    BloodStockItem stock, {
    int horizonDays = 7,
    StockForecastRegion region = StockForecastRegion.marmara,
    StockForecastSeason season = StockForecastSeason.standard,
    DateTime? startDate,
  }) {
    final safeHorizon = horizonDays.clamp(7, 14);
    final baseDate = startDate ?? DateTime.now();

    // Günlük brüt tüketim yüzdesi (ihtiyaç birimi + bölgesel & mevsimsel katsayı)
    final baseDrain = 3.2 + (stock.dailyNeedUnits / 16.0);
    final adjustedGrossDrain =
        baseDrain * region.consumptionFactor * season.seasonalFactor;

    final efficiency = _replenishmentEfficiency[stock.bloodGroup] ?? 0.72;
    final incomingReplenishment = baseDrain * efficiency;

    // Net günlük düşüş yüzdesi (minimum 0.4% pozitif drenaj veya hafif dengeleme)
    final dailyNetDrain =
        (adjustedGrossDrain - incomingReplenishment).clamp(0.4, 9.5);

    final points = <StockForecastPoint>[];
    int? criticalDay =
        stock.fillPercent <= criticalThresholdPercent ? 0 : null;

    for (var day = 0; day <= safeHorizon; day++) {
      // Hafta sonu / dalgalanma etkisi için hafif deterministik sinüs benzeri sapma
      final waveFactor = day == 0 ? 0.0 : ((day % 7 == 5 || day % 7 == 6) ? 0.85 : 0.0);
      final rawPercent = stock.fillPercent - (dailyNetDrain * day) - waveFactor;
      final clamped = rawPercent.clamp(4.0, 100.0);

      if (criticalDay == null && clamped <= criticalThresholdPercent) {
        criticalDay = day;
      }

      final date = baseDate.add(Duration(days: day));
      final label = day == 0
          ? 'Bugün'
          : '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';

      points.add(
        StockForecastPoint(
          dayOffset: day,
          predictedFillPercent: double.parse(clamped.toStringAsFixed(1)),
          dateLabel: label,
        ),
      );
    }

    final bool isAlert = criticalDay != null;
    final String warning;
    if (criticalDay == 0) {
      warning =
          '${stock.bloodGroup} stoğu kritik eşik altında (%${stock.fillPercent}) — acil çağrı ve takviye önerilir.';
    } else if (criticalDay != null) {
      warning =
          '${stock.bloodGroup} stoğu $criticalDay gün içinde kritik eşiğin (%28) altına inebilir.';
    } else {
      warning =
          '${stock.bloodGroup} stoğu önümüzdeki $safeHorizon gün boyunca kritik eşiğin üzerinde öngörülüyor.';
    }

    return BloodStockForecast(
      bloodGroup: stock.bloodGroup,
      currentFillPercent: stock.fillPercent,
      dailyNeedUnits: stock.dailyNeedUnits,
      dailyNetDrainPercent: double.parse(dailyNetDrain.toStringAsFixed(2)),
      horizonDays: safeHorizon,
      points: points,
      daysUntilCritical: criticalDay,
      warningMessage: warning,
      isCriticalAlert: isAlert,
    );
  }

  /// Tüm kan grupları için tahmin listesi üretir.
  static List<BloodStockForecast> forecastAll(
    List<BloodStockItem> stocks, {
    int horizonDays = 7,
    StockForecastRegion region = StockForecastRegion.marmara,
    StockForecastSeason season = StockForecastSeason.standard,
    DateTime? startDate,
  }) {
    return [
      for (final item in stocks)
        forecastForStock(
          item,
          horizonDays: horizonDays,
          region: region,
          season: season,
          startDate: startDate,
        ),
    ];
  }

  /// Yalnızca kritik azalma uyarısı veren kan gruplarını aciliyet sırasına göre döndürür.
  static List<BloodStockForecast> criticalAlerts(
    List<BloodStockForecast> forecasts,
  ) {
    final alerts = forecasts.where((f) => f.isCriticalAlert).toList();
    alerts.sort((a, b) {
      final dayA = a.daysUntilCritical ?? 999;
      final dayB = b.daysUntilCritical ?? 999;
      if (dayA != dayB) return dayA.compareTo(dayB);
      return a.currentFillPercent.compareTo(b.currentFillPercent);
    });
    return alerts;
  }
}
