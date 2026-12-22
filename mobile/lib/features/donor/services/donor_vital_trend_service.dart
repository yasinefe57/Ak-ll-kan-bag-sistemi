/// Bağış öncesi donör vital ölçüm kaydı.
class DonorVitalReading {
  const DonorVitalReading({
    required this.date,
    required this.hemoglobinGdL,
    required this.systolicMmHg,
    required this.diastolicMmHg,
    required this.pulseBpm,
  });

  final DateTime date;
  final double hemoglobinGdL;
  final int systolicMmHg;
  final int diastolicMmHg;
  final int pulseBpm;
}

class DonorVitalTrendSummary {
  const DonorVitalTrendSummary({
    required this.hasDeclineWarning,
    required this.latestHb,
    required this.deltaHb,
    required this.guidanceMessage,
  });

  final bool hasDeclineWarning;
  final double latestHb;
  final double deltaHb;
  final String guidanceMessage;
}

/// Hemoglobin ve vital bulgularda ardışık düşüş / alt sınır yaklaşımı analizi.
class DonorVitalTrendAnalyzer {
  DonorVitalTrendAnalyzer._();

  static const double lowerThresholdGdL = 12.8;

  static DonorVitalTrendSummary analyze(List<DonorVitalReading> readings) {
    if (readings.isEmpty) {
      return const DonorVitalTrendSummary(
        hasDeclineWarning: false,
        latestHb: 0,
        deltaHb: 0,
        guidanceMessage: 'Henüz vital ölçüm kaydı bulunmuyor.',
      );
    }

    final sorted = [...readings]..sort((a, b) => a.date.compareTo(b.date));
    final latest = sorted.last;
    final delta = sorted.length >= 2
        ? latest.hemoglobinGdL - sorted[sorted.length - 2].hemoglobinGdL
        : 0.0;

    var consecutiveDrops = 0;
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i].hemoglobinGdL < sorted[i - 1].hemoglobinGdL) {
        consecutiveDrops++;
      } else {
        consecutiveDrops = 0;
      }
    }

    final nearThreshold = latest.hemoglobinGdL < lowerThresholdGdL;
    final hasWarning = consecutiveDrops >= 2 || nearThreshold;

    final guidance = hasWarning
        ? 'Hemoglobin değerinizde ardışık düşüş veya alt sınıra (${lowerThresholdGdL.toStringAsFixed(1)} g/dL) yaklaşma tespit edildi. Bir sonraki bağış öncesi aile hekiminize danışmanız önerilir.'
        : 'Hemoglobin, tansiyon ve nabız değerleriniz bağış için güvenli aralıkta seyrediyor.';

    return DonorVitalTrendSummary(
      hasDeclineWarning: hasWarning,
      latestHb: latest.hemoglobinGdL,
      deltaHb: double.parse(delta.toStringAsFixed(1)),
      guidanceMessage: guidance,
    );
  }
}
