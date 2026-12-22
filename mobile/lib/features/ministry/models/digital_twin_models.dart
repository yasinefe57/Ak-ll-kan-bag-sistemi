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

enum AutonomousOrderStatus {
  pending('Onay Bekliyor'),
  approved('Onaylandı — Sevk Emri İletildi'),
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

  /// Belirli saat ufku (24 / 48 / 72 saat) sonunda tahmini kalan ünite.
  int projectedUnitsAfter(int horizonHours) {
    final days = horizonHours / 24.0;
    final consumed = (dailyConsumptionUnits * days).round();
    final effectiveDecayRate =
        (shelfLifeDecayPerHourPercent * condition.spoilageMultiplier) / 100.0;
    final spoiled = (currentUnits * effectiveDecayRate * horizonHours).round();
    final remaining = currentUnits - consumed - spoiled;
    return remaining < 0 ? 0 : remaining;
  }

  bool willBottleneckIn(int horizonHours) =>
      projectedUnitsAfter(horizonHours) < criticalThresholdUnits;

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

  double get effectiveEtaHours => baseEtaHours + condition.delayHours;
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
  });

  final int horizonHours;
  final List<DigitalTwinNode> nodes;
  final List<DigitalTwinEdge> edges;
  final List<AutonomousLogisticsOrder> orders;

  int get bottleneckCount =>
      nodes.where((n) => n.willBottleneckIn(horizonHours)).length;

  int get pendingOrderCount =>
      orders.where((o) => o.status == AutonomousOrderStatus.pending).length;

  int get approvedOrderCount =>
      orders.where((o) => o.status == AutonomousOrderStatus.approved).length;
}
