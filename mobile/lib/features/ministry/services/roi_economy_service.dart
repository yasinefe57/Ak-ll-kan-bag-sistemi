/// Aylık fire tasarrufu ve TL karşılığı veri noktası.
class RoiMonthlyPoint {
  const RoiMonthlyPoint({
    required this.monthLabel,
    required this.savedUnits,
    required this.savedTl,
  });

  final String monthLabel;
  final int savedUnits;
  final double savedTl;
}

/// Kamu Ekonomisi (ROI) ve Fire Tasarrufu özeti.
class RoiEconomySummary {
  const RoiEconomySummary({
    required this.scopeLabel,
    required this.fefoSavedUnits,
    required this.exchangeSavedUnits,
    required this.unitCostTl,
    required this.annualSavedTl,
    required this.wasteReductionPercent,
    required this.monthlyTrend,
  });

  final String scopeLabel;
  final int fefoSavedUnits;
  final int exchangeSavedUnits;
  final double unitCostTl;
  final double annualSavedTl;
  final double wasteReductionPercent;
  final List<RoiMonthlyPoint> monthlyTrend;

  int get totalSavedUnits => fefoSavedUnits + exchangeSavedUnits;
}

/// FEFO ve hastaneler arası takas sayesinde imhadan kurtarılan ünite
/// ve yıllık TL kamu tasarrufu hesaplama servisi (simülasyon).
class RoiEconomyService {
  RoiEconomyService._();

  static const double defaultUnitCostTl = 2450.0;

  static RoiEconomySummary computeSummary({
    bool isHospitalScope = false,
    String? hospitalName,
    int extraExchangeUnits = 0,
    double unitCostTl = defaultUnitCostTl,
  }) {
    final baseFefo = isHospitalScope ? 142 : 4860;
    final baseExchange = (isHospitalScope ? 64 : 2190) + extraExchangeUnits;
    final totalSaved = baseFefo + baseExchange;

    // 6 aylık örnek trend (yıllık projeksiyon x2)
    final factors = <double>[0.13, 0.15, 0.16, 0.17, 0.19, 0.20];
    const months = ['Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
    final sixMonthTotalUnits = (totalSaved * 0.52).round();

    final trend = <RoiMonthlyPoint>[
      for (var i = 0; i < months.length; i++)
        RoiMonthlyPoint(
          monthLabel: months[i],
          savedUnits: (sixMonthTotalUnits * factors[i]).round(),
          savedTl: (sixMonthTotalUnits * factors[i]).round() * unitCostTl,
        ),
    ];

    final annualTl = totalSaved * unitCostTl;

    return RoiEconomySummary(
      scopeLabel: isHospitalScope
          ? (hospitalName ?? 'Kurum İçi FEFO & Takas Tasarrufu')
          : 'Ulusal Kamu Tasarrufu (81 İl FEFO + Takas)',
      fefoSavedUnits: baseFefo,
      exchangeSavedUnits: baseExchange,
      unitCostTl: unitCostTl,
      annualSavedTl: annualTl,
      wasteReductionPercent: isHospitalScope ? 68.4 : 74.2,
      monthlyTrend: trend,
    );
  }

  /// Sayıyı Türkçe binlik ayraçlı TL metnine çevirir (ör. 17.272.500 TL).
  static String formatTl(double amount) {
    final rounded = amount.round();
    final digits = rounded.toString();
    final sb = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final revIdx = digits.length - i;
      sb.write(digits[i]);
      if (revIdx > 1 && (revIdx - 1) % 3 == 0) {
        sb.write('.');
      }
    }
    return '${sb.toString()} TL';
  }
}
