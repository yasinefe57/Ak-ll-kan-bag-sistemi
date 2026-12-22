enum PathogenType {
  all('Tümü'),
  hbv('HBV'),
  hcv('HCV'),
  hiv('HIV'),
  syphilis('Sifiliz');

  const PathogenType(this.label);
  final String label;
}

enum EpidemiologyRiskLevel {
  normal('Normal'),
  watch('İzlem'),
  earlyWarning('Erken Uyarı');

  const EpidemiologyRiskLevel(this.label);
  final String label;
}

/// Tamamen anonimleştirilmiş il/ilçe bazlı epidemiyolojik tarama özeti.
/// KVKK gereği hiçbir donör adı, TCKN veya kimlik alanı içermez.
class EpidemiologyAlertItem {
  const EpidemiologyAlertItem({
    required this.regionCode,
    required this.province,
    required this.district,
    required this.pathogen,
    required this.baselineRatePercent,
    required this.currentRatePercent,
    required this.zScore,
    required this.weeklyTrend,
  });

  final String regionCode;
  final String province;
  final String district;
  final PathogenType pathogen;
  final double baselineRatePercent;
  final double currentRatePercent;
  final double zScore;
  final List<double> weeklyTrend;

  EpidemiologyRiskLevel get riskLevel {
    if (zScore >= 2.2) return EpidemiologyRiskLevel.earlyWarning;
    if (zScore >= 1.4) return EpidemiologyRiskLevel.watch;
    return EpidemiologyRiskLevel.normal;
  }

  double get deltaPercent => currentRatePercent - baselineRatePercent;
}

/// Laboratuvar tarama sonuçlarında bölgesel pozitiflik artışını
/// donör kimliklerini tamamen anonimleştirerek analiz eden radar servisi.
class EpidemiologyRadarService {
  EpidemiologyRadarService._();

  static List<EpidemiologyAlertItem> evaluate({
    PathogenType filter = PathogenType.all,
    bool simulateSpike = false,
  }) {
    final base = <EpidemiologyAlertItem>[
      EpidemiologyAlertItem(
        regionCode: 'TR-34-AVP',
        province: 'İstanbul',
        district: 'Esenyurt / Başakşehir Hattı',
        pathogen: PathogenType.hbv,
        baselineRatePercent: 0.42,
        currentRatePercent: simulateSpike ? 1.18 : 0.78,
        zScore: simulateSpike ? 2.95 : 1.75,
        weeklyTrend: simulateSpike
            ? const [0.40, 0.44, 0.55, 0.72, 0.94, 1.18]
            : const [0.41, 0.43, 0.49, 0.58, 0.69, 0.78],
      ),
      EpidemiologyAlertItem(
        regionCode: 'TR-01-CKR',
        province: 'Adana',
        district: 'Seyhan / Yüreğir',
        pathogen: PathogenType.hcv,
        baselineRatePercent: 0.21,
        currentRatePercent: simulateSpike ? 0.64 : 0.51,
        zScore: simulateSpike ? 2.65 : 2.25,
        weeklyTrend: simulateSpike
            ? const [0.20, 0.22, 0.31, 0.42, 0.53, 0.64]
            : const [0.20, 0.22, 0.27, 0.35, 0.44, 0.51],
      ),
      const EpidemiologyAlertItem(
        regionCode: 'TR-06-CNK',
        province: 'Ankara',
        district: 'Çankaya / Yenimahalle',
        pathogen: PathogenType.syphilis,
        baselineRatePercent: 0.14,
        currentRatePercent: 0.19,
        zScore: 0.95,
        weeklyTrend: [0.14, 0.13, 0.15, 0.16, 0.18, 0.19],
      ),
      const EpidemiologyAlertItem(
        regionCode: 'TR-35-KNK',
        province: 'İzmir',
        district: 'Konak / Bornova',
        pathogen: PathogenType.hiv,
        baselineRatePercent: 0.05,
        currentRatePercent: 0.07,
        zScore: 0.80,
        weeklyTrend: [0.05, 0.05, 0.06, 0.06, 0.07, 0.07],
      ),
    ];

    if (filter == PathogenType.all) return base;
    return base.where((item) => item.pathogen == filter).toList();
  }
}
