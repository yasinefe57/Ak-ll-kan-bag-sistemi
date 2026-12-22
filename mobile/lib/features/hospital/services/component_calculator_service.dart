/// Klinik senaryo türleri.
enum ClinicalScenario {
  acuteTrauma('Akut Travma'),
  majorSurgery('Majör Ameliyat'),
  chronicAnemia('Kronik Anemi');

  const ClinicalScenario(this.label);

  final String label;
}

/// Kan bileşeni ihtiyaç hesaplama çıktısı.
class ComponentCalculationResult {
  const ComponentCalculationResult({
    required this.erythrocyteUnits,
    required this.plateletUnits,
    required this.plasmaUnits,
    required this.estimatedHbRise,
    required this.clinicalNote,
  });

  final int erythrocyteUnits;
  final int plateletUnits;
  final int plasmaUnits;
  final double estimatedHbRise;
  final String clinicalNote;
}

/// Hasta kilosu, mevcut Hb, hedef Hb ve klinik senaryoya göre tahmini
/// Eritrosit Süspansiyonu, Trombosit ve TDP ünite ihtiyacını hesaplar.
class ComponentCalculatorService {
  ComponentCalculatorService._();

  static ComponentCalculationResult calculate({
    required double weightKg,
    required double currentHb,
    required double targetHb,
    required ClinicalScenario scenario,
  }) {
    final safeWeight = weightKg.clamp(10.0, 220.0);
    final hbDeficit = (targetHb - currentHb).clamp(0.0, 14.0);

    // Yetişkin (70 kg) bireyde 1 ünite Eritrosit Süspansiyonu Hb'yi ~1.0 g/dL yükseltir.
    var esUnits = hbDeficit <= 0
        ? 0
        : (hbDeficit * (safeWeight / 70.0)).ceil().clamp(1, 16);

    int pltUnits = 0;
    int tdpUnits = 0;
    String note;

    switch (scenario) {
      case ClinicalScenario.acuteTrauma:
        if (esUnits < 2) esUnits = 2;
        pltUnits = esUnits >= 4 ? 2 : 1;
        tdpUnits = esUnits >= 4 ? 3 : 2;
        note =
            'Masif kanama / akut travma protokolü: 1:1:1 dengeli replasman ve koagülopati takibi önerilir.';
        break;
      case ClinicalScenario.majorSurgery:
        if (esUnits == 0 && hbDeficit > 0) esUnits = 1;
        pltUnits = esUnits >= 3 ? 1 : 0;
        tdpUnits = esUnits >= 3 ? 2 : 1;
        note =
            'Majör cerrahi hazırlığı: Ameliyat öncesi cross-match rezervi ve koagülasyon paneli kontrol edilmelidir.';
        break;
      case ClinicalScenario.chronicAnemia:
        pltUnits = 0;
        tdpUnits = 0;
        note =
            'Kronik anemi: Yavaş infüzyon hızı ve hacim yüklenmesi (TACO) açısından klinik izlem önerilir.';
        break;
    }

    final estRise =
        esUnits == 0 ? 0.0 : (esUnits / (safeWeight / 70.0)).clamp(0.5, 14.0);

    return ComponentCalculationResult(
      erythrocyteUnits: esUnits,
      plateletUnits: pltUnits,
      plasmaUnits: tdpUnits,
      estimatedHbRise: double.parse(estRise.toStringAsFixed(1)),
      clinicalNote: note,
    );
  }
}
