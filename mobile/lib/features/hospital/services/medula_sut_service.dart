/// Kan bileşeni SGK / MEDULA SUT eşleştirme kalemi.
class SutComponentItem {
  const SutComponentItem({
    required this.componentName,
    required this.sutCode,
    required this.unitPriceTl,
    required this.unitsDispensed,
  });

  final String componentName;
  final String sutCode;
  final double unitPriceTl;
  final int unitsDispensed;

  double get totalCostTl => unitPriceTl * unitsDispensed;
}

/// Hastane kan bileşeni çıkışı SGK / MEDULA faturalandırma özeti.
class MedulaBillingSummary {
  const MedulaBillingSummary({
    required this.periodLabel,
    required this.items,
  });

  final String periodLabel;
  final List<SutComponentItem> items;

  int get totalUnits => items.fold(0, (sum, item) => sum + item.unitsDispensed);

  double get totalCostTl =>
      items.fold(0.0, (sum, item) => sum + item.totalCostTl);
}

/// SGK / MEDULA SUT Kodu eşleştirme ve faturalandırma simülasyon servisi.
class MedulaSutService {
  MedulaSutService._();

  static const Map<String, ({String sutCode, double unitPriceTl})> catalog = {
    'Eritrosit Süspansiyonu': (sutCode: '704.900', unitPriceTl: 1850.0),
    'Trombosit Süspansiyonu (Random)': (
      sutCode: '704.910',
      unitPriceTl: 1420.0,
    ),
    'Aferez Trombosit': (sutCode: '704.920', unitPriceTl: 4650.0),
    'Taze Donmuş Plazma (TDP)': (sutCode: '704.930', unitPriceTl: 1180.0),
  };

  static MedulaBillingSummary buildMonthlySummary({
    int readyOrderCount = 1,
  }) {
    final multiplier = readyOrderCount.clamp(1, 20);
    return MedulaBillingSummary(
      periodLabel: 'Aralık 2026 — Kurumsal MEDULA Ön Dökümü (Simülasyon)',
      items: [
        SutComponentItem(
          componentName: 'Eritrosit Süspansiyonu',
          sutCode: catalog['Eritrosit Süspansiyonu']!.sutCode,
          unitPriceTl: catalog['Eritrosit Süspansiyonu']!.unitPriceTl,
          unitsDispensed: 84 + multiplier * 2,
        ),
        SutComponentItem(
          componentName: 'Trombosit Süspansiyonu (Random)',
          sutCode: catalog['Trombosit Süspansiyonu (Random)']!.sutCode,
          unitPriceTl: catalog['Trombosit Süspansiyonu (Random)']!.unitPriceTl,
          unitsDispensed: 36 + multiplier,
        ),
        SutComponentItem(
          componentName: 'Aferez Trombosit',
          sutCode: catalog['Aferez Trombosit']!.sutCode,
          unitPriceTl: catalog['Aferez Trombosit']!.unitPriceTl,
          unitsDispensed: 14,
        ),
        SutComponentItem(
          componentName: 'Taze Donmuş Plazma (TDP)',
          sutCode: catalog['Taze Donmuş Plazma (TDP)']!.sutCode,
          unitPriceTl: catalog['Taze Donmuş Plazma (TDP)']!.unitPriceTl,
          unitsDispensed: 52,
        ),
      ],
    );
  }
}
