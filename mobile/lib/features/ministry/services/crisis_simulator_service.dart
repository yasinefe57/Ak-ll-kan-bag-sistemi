import '../models/ministry_models.dart';

/// "What-If" Ulusal Kriz Simülatörü senaryo tipleri.
enum CrisisScenarioType {
  majorEarthquake(
    'Büyük Deprem',
    1.45,
    ['İstanbul', 'Bursa', 'Adana'],
  ),
  massCasualty(
    'Toplu Kaza',
    1.25,
    ['Ankara', 'İzmir'],
  ),
  holidaySeasonalDrop(
    'Bayram Tatili / Mevsimsel Düşüş',
    1.10,
    [],
  );

  const CrisisScenarioType(
    this.label,
    this.demandMultiplier,
    this.epicenterProvinces,
  );

  final String label;
  final double demandMultiplier;
  final List<String> epicenterProvinces;
}

class ProvinceCrisisProjection {
  const ProvinceCrisisProjection({
    required this.provinceName,
    required this.currentFillPercent,
    required this.projectedFillPercent,
    required this.hoursToCritical,
    required this.estimatedUnitDeficit,
  });

  final String provinceName;
  final int currentFillPercent;
  final int projectedFillPercent;
  final int hoursToCritical;
  final int estimatedUnitDeficit;

  bool get isCritical => projectedFillPercent <= 35;
}

class CrisisReinforcementPlan {
  const CrisisReinforcementPlan({
    required this.fromProvince,
    required this.toProvince,
    required this.recommendedUnits,
  });

  final String fromProvince;
  final String toProvince;
  final int recommendedUnits;
}

class CrisisSimulationReport {
  const CrisisSimulationReport({
    required this.scenario,
    required this.donationDropPercent,
    required this.projections,
    required this.reinforcementPlans,
  });

  final CrisisScenarioType scenario;
  final int donationDropPercent;
  final List<ProvinceCrisisProjection> projections;
  final List<CrisisReinforcementPlan> reinforcementPlans;

  List<ProvinceCrisisProjection> get criticalProjections =>
      projections.where((p) => p.isCritical).toList();

  int get totalUnitDeficit =>
      projections.fold<int>(0, (sum, p) => sum + p.estimatedUnitDeficit);
}

/// Bakanlık "What-If" Ulusal Kriz Simülatörü hesaplama motoru.
class CrisisSimulatorService {
  CrisisSimulatorService._();

  static CrisisSimulationReport simulate({
    required List<ProvinceStockStatus> provinces,
    required CrisisScenarioType scenario,
    required int donationDropPercent,
  }) {
    final safeDrop = donationDropPercent.clamp(20, 50);
    final dropFactor = safeDrop / 100.0;

    final projections = <ProvinceCrisisProjection>[];
    final safeSurplus = <ProvinceStockStatus>[];

    for (final p in provinces) {
      final isEpicenter = scenario.epicenterProvinces.contains(p.provinceName);
      final localMultiplier =
          isEpicenter ? scenario.demandMultiplier : 1.0 + (scenario.demandMultiplier - 1.0) * 0.35;

      // Beklenen stok düşüşü: bağış kaybı + kriz talep çarpanı
      final lossPercent = (dropFactor * 42 * localMultiplier).round();
      final projectedFill = (p.fillPercent - lossPercent).clamp(5, 100);

      final hoursToCritical = projectedFill <= 35
          ? ((p.fillPercent - 20).clamp(2, 48) / localMultiplier).round().clamp(4, 48)
          : ((projectedFill - 35) * 2.2).round().clamp(24, 168);

      final unitDeficit = projectedFill < 45
          ? ((45 - projectedFill) * (p.activeHospitals * 0.45)).round().clamp(15, 950)
          : 0;

      projections.add(
        ProvinceCrisisProjection(
          provinceName: p.provinceName,
          currentFillPercent: p.fillPercent,
          projectedFillPercent: projectedFill,
          hoursToCritical: hoursToCritical,
          estimatedUnitDeficit: unitDeficit,
        ),
      );

      if (projectedFill >= 48) {
        safeSurplus.add(p);
      }
    }

    projections.sort(
      (a, b) => a.projectedFillPercent.compareTo(b.projectedFillPercent),
    );
    safeSurplus.sort((a, b) => b.fillPercent.compareTo(a.fillPercent));

    final plans = <CrisisReinforcementPlan>[];
    if (safeSurplus.isNotEmpty) {
      var donorIdx = 0;
      for (final crit in projections.where((p) => p.estimatedUnitDeficit > 0)) {
        final source = safeSurplus[donorIdx % safeSurplus.length];
        donorIdx++;
        if (source.provinceName == crit.provinceName) continue;
        plans.add(
          CrisisReinforcementPlan(
            fromProvince: source.provinceName,
            toProvince: crit.provinceName,
            recommendedUnits: (crit.estimatedUnitDeficit * 0.65).round().clamp(20, 400),
          ),
        );
      }
    }

    return CrisisSimulationReport(
      scenario: scenario,
      donationDropPercent: safeDrop,
      projections: projections,
      reinforcementPlans: plans,
    );
  }
}
