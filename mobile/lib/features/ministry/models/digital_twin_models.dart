/// Ulusal Kan Tedarik Zinciri "Dijital İkiz" (Digital Twin) veri modelleri.

enum SupplyNodeType {
  regionalBloodCenter('Bölge Kan Merkezi (BKM)'),
  regionalLab('Bölge Laboratuvarı'),
  hospital('Hastane Transfüzyon Merkezi');

  const SupplyNodeType(this.label);
  final String label;
}

enum WeatherTrafficCondition {
  clear('Normal Akış', 0.0, 1.0),
  heavyTraffic('Yoğun Trafik (+2s)', 2.0, 1.15),
  adverseWeather('Olumsuz Hava (+5s)', 5.0, 1.35);

  const WeatherTrafficCondition(
    this.label,
    this.delayHours,
    this.spoilageMultiplier,
  );
  final String label;
  final double delayHours;
  final double spoilageMultiplier;
}

/// Dijital İkiz What-If Kriz Senaryosu.
enum DigitalTwinScenario {
  normal('Normal Akış', 1.0, 0.0, 1.0),
  holidaySurge('Bayram Tatili (+%40 Talep Artışı)', 1.40, 1.0, 1.08),
  winterStorm('Kış Fırtınası (Kara Yolu +5 Saat Gecikme)', 1.15, 5.0, 1.25);

  const DigitalTwinScenario(
    this.label,
    this.demandMultiplier,
    this.extraRoadDelayHours,
    this.extraSpoilageMultiplier,
  );

  final String label;
  final double demandMultiplier;
  final double extraRoadDelayHours;
  final double extraSpoilageMultiplier;
}

enum AutonomousOrderStatus {
  pending('Onay Bekliyor'),
  approved('Sevkiyatta'),
  postponed('Ertelendi');

  const AutonomousOrderStatus(this.label);
  final String label;
}

class DigitalTwinNode {
  const DigitalTwinNode({
    required this.id,
    required this.city,
    required this.name,
    required this.type,
    required this.bloodGroup,
    required this.currentUnits,
    required this.dailyConsumptionUnits,
    required this.criticalThresholdUnits,
    required this.shelfLifeDecayPerHourPercent,
    required this.condition,
    required this.normX,
    required this.normY,
  });

  final String id;
  final String city;
  final String name;
  final SupplyNodeType type;
  final String bloodGroup;
  final int currentUnits;
  final int dailyConsumptionUnits;
  final int criticalThresholdUnits;
  final double shelfLifeDecayPerHourPercent;
  final WeatherTrafficCondition condition;

  /// Şematik akış haritasındaki normalize koordinatlar (0.0 – 1.0).
  final double normX;
  final double normY;

  /// Belirli saat ufku (24 / 48 / 72 saat) ve kriz senaryosu sonunda tahmini kalan ünite.
  int projectedUnitsAfter(
    int horizonHours, {
    DigitalTwinScenario scenario = DigitalTwinScenario.normal,
  }) {
    final days = horizonHours / 24.0;
    final consumed =
        (dailyConsumptionUnits * scenario.demandMultiplier * days).round();
    final effectiveDecayRate = (shelfLifeDecayPerHourPercent *
            condition.spoilageMultiplier *
            scenario.extraSpoilageMultiplier) /
        100.0;
    final spoiled = (currentUnits * effectiveDecayRate * horizonHours).round();
    final remaining = currentUnits - consumed - spoiled;
    return remaining < 0 ? 0 : remaining;
  }

  /// Darboğaz açığını (sıfıra sabitlenmemiş gerçek net fark) hesaplar.
  int projectedDeficitFor(
    int horizonHours, {
    DigitalTwinScenario scenario = DigitalTwinScenario.normal,
  }) {
    final days = horizonHours / 24.0;
    final consumed =
        (dailyConsumptionUnits * scenario.demandMultiplier * days).round();
    final effectiveDecayRate = (shelfLifeDecayPerHourPercent *
            condition.spoilageMultiplier *
            scenario.extraSpoilageMultiplier) /
        100.0;
    final spoiled = (currentUnits * effectiveDecayRate * horizonHours).round();
    final rawRemaining = currentUnits - consumed - spoiled;
    final targetSafeLevel = criticalThresholdUnits + 12;
    return (targetSafeLevel - rawRemaining).clamp(0, 120);
  }

  bool willBottleneckIn(
    int horizonHours, {
    DigitalTwinScenario scenario = DigitalTwinScenario.normal,
  }) =>
      projectedUnitsAfter(horizonHours, scenario: scenario) <
      criticalThresholdUnits;

  DigitalTwinNode copyWith({
    int? currentUnits,
    WeatherTrafficCondition? condition,
  }) {
    return DigitalTwinNode(
      id: id,
      city: city,
      name: name,
      type: type,
      bloodGroup: bloodGroup,
      currentUnits: currentUnits ?? this.currentUnits,
      dailyConsumptionUnits: dailyConsumptionUnits,
      criticalThresholdUnits: criticalThresholdUnits,
      shelfLifeDecayPerHourPercent: shelfLifeDecayPerHourPercent,
      condition: condition ?? this.condition,
      normX: normX,
      normY: normY,
    );
  }
}

class DigitalTwinEdge {
  const DigitalTwinEdge({
    required this.fromNodeId,
    required this.toNodeId,
    required this.distanceKm,
    required this.baseEtaHours,
    required this.condition,
  });

  final String fromNodeId;
  final String toNodeId;
  final int distanceKm;
  final double baseEtaHours;
  final WeatherTrafficCondition condition;

  double effectiveEtaHours({
    DigitalTwinScenario scenario = DigitalTwinScenario.normal,
  }) =>
      baseEtaHours + condition.delayHours + scenario.extraRoadDelayHours;
}

class AutonomousLogisticsOrder {
  const AutonomousLogisticsOrder({
    required this.id,
    required this.sourceNodeId,
    required this.sourceCity,
    required this.targetNodeId,
    required this.targetCity,
    required this.bloodGroup,
    required this.componentName,
    required this.units,
    required this.dispatchTimeLabel,
    required this.etaHours,
    required this.reasonSummary,
    required this.status,
  });

  final String id;
  final String sourceNodeId;
  final String sourceCity;
  final String targetNodeId;
  final String targetCity;
  final String bloodGroup;
  final String componentName;
  final int units;
  final String dispatchTimeLabel;
  final double etaHours;
  final String reasonSummary;
  final AutonomousOrderStatus status;

  String get directiveText =>
      '$sourceCity şehrindeki $units ünite $bloodGroup $componentName '
      'bugün $dispatchTimeLabel sevkiyatıyla $targetCity şehrine kaydır';

  AutonomousLogisticsOrder copyWith({AutonomousOrderStatus? status}) {
    return AutonomousLogisticsOrder(
      id: id,
      sourceNodeId: sourceNodeId,
      sourceCity: sourceCity,
      targetNodeId: targetNodeId,
      targetCity: targetCity,
      bloodGroup: bloodGroup,
      componentName: componentName,
      units: units,
      dispatchTimeLabel: dispatchTimeLabel,
      etaHours: etaHours,
      reasonSummary: reasonSummary,
      status: status ?? this.status,
    );
  }
}

class DigitalTwinSnapshot {
  const DigitalTwinSnapshot({
    required this.horizonHours,
    required this.nodes,
    required this.edges,
    required this.orders,
    this.scenario = DigitalTwinScenario.normal,
  });

  final int horizonHours;
  final List<DigitalTwinNode> nodes;
  final List<DigitalTwinEdge> edges;
  final List<AutonomousLogisticsOrder> orders;
  final DigitalTwinScenario scenario;

  int get bottleneckCount => nodes
      .where((n) => n.willBottleneckIn(horizonHours, scenario: scenario))
      .length;

  int get pendingOrderCount =>
      orders.where((o) => o.status == AutonomousOrderStatus.pending).length;

  int get approvedOrderCount =>
      orders.where((o) => o.status == AutonomousOrderStatus.approved).length;
}
