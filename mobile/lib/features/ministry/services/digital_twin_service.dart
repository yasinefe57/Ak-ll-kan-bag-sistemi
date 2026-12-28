import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../models/digital_twin_models.dart';

/// Ulusal Kan Tedarik Zinciri Dijital İkiz simülasyon ve otonom dengeleme motoru.
class DigitalTwinService {
  const DigitalTwinService._();

  static List<DigitalTwinNode> seedNodes() => const [
        DigitalTwinNode(
          id: 'twin-ist-bkm',
          city: 'İstanbul',
          name: 'Marmara Bölge Kan Merkezi',
          type: SupplyNodeType.regionalBloodCenter,
          bloodGroup: 'B+',
          currentUnits: 240,
          dailyConsumptionUnits: 34,
          criticalThresholdUnits: 70,
          shelfLifeDecayPerHourPercent: 0.08,
          condition: WeatherTrafficCondition.heavyTraffic,
          normX: 0.22,
          normY: 0.24,
        ),
        DigitalTwinNode(
          id: 'twin-ank-bkm',
          city: 'Ankara',
          name: 'Orta Anadolu BKM & Lab',
          type: SupplyNodeType.regionalLab,
          bloodGroup: 'B+',
          currentUnits: 195,
          dailyConsumptionUnits: 24,
          criticalThresholdUnits: 60,
          shelfLifeDecayPerHourPercent: 0.06,
          condition: WeatherTrafficCondition.clear,
          normX: 0.48,
          normY: 0.40,
        ),
        DigitalTwinNode(
          id: 'twin-izm-hst',
          city: 'İzmir',
          name: 'Ege Üniversitesi Transfüzyon',
          type: SupplyNodeType.hospital,
          bloodGroup: '0-',
          currentUnits: 46,
          dailyConsumptionUnits: 16,
          criticalThresholdUnits: 35,
          shelfLifeDecayPerHourPercent: 0.11,
          condition: WeatherTrafficCondition.clear,
          normX: 0.16,
          normY: 0.64,
        ),
        DigitalTwinNode(
          id: 'twin-ada-hst',
          city: 'Adana',
          name: 'Çukurova Şehir Hastanesi',
          type: SupplyNodeType.hospital,
          bloodGroup: 'B+',
          currentUnits: 68,
          dailyConsumptionUnits: 22,
          criticalThresholdUnits: 40,
          shelfLifeDecayPerHourPercent: 0.14,
          condition: WeatherTrafficCondition.adverseWeather,
          normX: 0.62,
          normY: 0.78,
        ),
        DigitalTwinNode(
          id: 'twin-trb-lab',
          city: 'Trabzon',
          name: 'Doğu Karadeniz Bölge Lab',
          type: SupplyNodeType.regionalLab,
          bloodGroup: 'A+',
          currentUnits: 138,
          dailyConsumptionUnits: 14,
          criticalThresholdUnits: 45,
          shelfLifeDecayPerHourPercent: 0.07,
          condition: WeatherTrafficCondition.adverseWeather,
          normX: 0.80,
          normY: 0.22,
        ),
        DigitalTwinNode(
          id: 'twin-gaz-hst',
          city: 'Gaziantep',
          name: 'Gaziantep Travma Merkezi',
          type: SupplyNodeType.hospital,
          bloodGroup: '0-',
          currentUnits: 42,
          dailyConsumptionUnits: 15,
          criticalThresholdUnits: 38,
          shelfLifeDecayPerHourPercent: 0.13,
          condition: WeatherTrafficCondition.heavyTraffic,
          normX: 0.78,
          normY: 0.76,
        ),
      ];

  static List<DigitalTwinEdge> seedEdges() => const [
        DigitalTwinEdge(
          fromNodeId: 'twin-ist-bkm',
          toNodeId: 'twin-ank-bkm',
          distanceKm: 450,
          baseEtaHours: 5.0,
          condition: WeatherTrafficCondition.heavyTraffic,
        ),
        DigitalTwinEdge(
          fromNodeId: 'twin-ank-bkm',
          toNodeId: 'twin-ada-hst',
          distanceKm: 490,
          baseEtaHours: 5.5,
          condition: WeatherTrafficCondition.adverseWeather,
        ),
        DigitalTwinEdge(
          fromNodeId: 'twin-ist-bkm',
          toNodeId: 'twin-izm-hst',
          distanceKm: 480,
          baseEtaHours: 4.8,
          condition: WeatherTrafficCondition.clear,
        ),
        DigitalTwinEdge(
          fromNodeId: 'twin-ank-bkm',
          toNodeId: 'twin-trb-lab',
          distanceKm: 730,
          baseEtaHours: 8.0,
          condition: WeatherTrafficCondition.adverseWeather,
        ),
        DigitalTwinEdge(
          fromNodeId: 'twin-trb-lab',
          toNodeId: 'twin-gaz-hst',
          distanceKm: 640,
          baseEtaHours: 7.5,
          condition: WeatherTrafficCondition.heavyTraffic,
        ),
      ];

  /// 24/48/72 saatlik ufku ve seçili kriz senaryosuna göre darboğaza girecek
  /// düğümleri belirler ve fazla stoku olan kaynaklardan otonom emirler üretir.
  static List<AutonomousLogisticsOrder> generateAutonomousOrders({
    required List<DigitalTwinNode> nodes,
    required List<DigitalTwinEdge> edges,
    required int horizonHours,
    DigitalTwinScenario scenario = DigitalTwinScenario.normal,
  }) {
    final bottlenecks = nodes
        .where((n) => n.willBottleneckIn(horizonHours, scenario: scenario))
        .toList();
    final surplusNodes = nodes
        .where((n) =>
            !n.willBottleneckIn(horizonHours, scenario: scenario) &&
            n.projectedUnitsAfter(horizonHours, scenario: scenario) >
                n.criticalThresholdUnits + 15)
        .toList();

    if (bottlenecks.isEmpty || surplusNodes.isEmpty) {
      return const [];
    }

    final orders = <AutonomousLogisticsOrder>[];
    for (var i = 0; i < bottlenecks.length; i++) {
      final target = bottlenecks[i];
      // Doğrudan bağlantılı fazla stoklu kaynak öncelikli
      final connectedSources = surplusNodes.where(
        (s) =>
            s.id != target.id &&
            edges.any(
              (e) =>
                  (e.fromNodeId == s.id && e.toNodeId == target.id) ||
                  (e.toNodeId == s.id && e.fromNodeId == target.id),
            ),
      );
      final sameGroupSource = surplusNodes.where(
        (s) => s.bloodGroup == target.bloodGroup && s.id != target.id,
      );
      final source = connectedSources.isNotEmpty
          ? connectedSources.first
          : (sameGroupSource.isNotEmpty
              ? sameGroupSource.first
              : surplusNodes[i % surplusNodes.length]);

      final projectedTarget =
          target.projectedUnitsAfter(horizonHours, scenario: scenario);
      final deficit =
          target.projectedDeficitFor(horizonHours, scenario: scenario);
      final transferUnits = deficit.clamp(25, 65);
      final dispatchHour = i == 0 ? '14:00' : '${15 + i}:30';

      final matchingEdge = edges.where(
        (e) =>
            (e.fromNodeId == source.id && e.toNodeId == target.id) ||
            (e.toNodeId == source.id && e.fromNodeId == target.id),
      );
      final eta = matchingEdge.isNotEmpty
          ? matchingEdge.first.effectiveEtaHours(scenario: scenario)
          : 5.5 +
              target.condition.delayHours +
              scenario.extraRoadDelayHours;

      orders.add(
        AutonomousLogisticsOrder(
          id: 'twin-ord-${scenario.name}-${horizonHours}h-${i + 1}',
          sourceNodeId: source.id,
          sourceCity: source.city,
          targetNodeId: target.id,
          targetCity: target.city,
          bloodGroup: target.bloodGroup,
          componentName: target.bloodGroup == '0-'
              ? 'eritrosit (acil rezerv)'
              : 'eritrosit',
          units: transferUnits,
          dispatchTimeLabel: dispatchHour,
          etaHours: eta,
          reasonSummary:
              '$horizonHours saatlik tahmin (${scenario.label}): ${target.city} tahmini $projectedTarget üniteye düşüyor '
              '(Eşik: ${target.criticalThresholdUnits}).',
          status: AutonomousOrderStatus.pending,
        ),
      );
    }
    return orders;
  }
}

class DigitalTwinNotifier extends StateNotifier<DigitalTwinSnapshot> {
  DigitalTwinNotifier(this._ref)
      : super(_buildInitialSnapshot(horizonHours: 72));

  final Ref _ref;

  static DigitalTwinSnapshot _buildInitialSnapshot({
    required int horizonHours,
    DigitalTwinScenario scenario = DigitalTwinScenario.normal,
    List<DigitalTwinNode>? customNodes,
  }) {
    final nodes = customNodes ?? DigitalTwinService.seedNodes();
    final edges = DigitalTwinService.seedEdges();
    final orders = DigitalTwinService.generateAutonomousOrders(
      nodes: nodes,
      edges: edges,
      horizonHours: horizonHours,
      scenario: scenario,
    );
    return DigitalTwinSnapshot(
      horizonHours: horizonHours,
      nodes: nodes,
      edges: edges,
      orders: orders,
      scenario: scenario,
    );
  }

  void setHorizonHours(int hours) {
    final orders = DigitalTwinService.generateAutonomousOrders(
      nodes: state.nodes,
      edges: state.edges,
      horizonHours: hours,
      scenario: state.scenario,
    );
    state = DigitalTwinSnapshot(
      horizonHours: hours,
      nodes: state.nodes,
      edges: state.edges,
      orders: orders,
      scenario: state.scenario,
    );
  }

  /// What-If Kriz Senaryosunu değiştirir; illerin tahmini stoklarını, kritik
  /// durumlarını, ETA'ları ve otonom sevkiyat emirlerini dinamik yeniden hesaplar.
  void setScenario(DigitalTwinScenario scenario) {
    final freshNodes = DigitalTwinService.seedNodes();
    final orders = DigitalTwinService.generateAutonomousOrders(
      nodes: freshNodes,
      edges: state.edges,
      horizonHours: state.horizonHours,
      scenario: scenario,
    );
    state = DigitalTwinSnapshot(
      horizonHours: state.horizonHours,
      nodes: freshNodes,
      edges: state.edges,
      orders: orders,
      scenario: scenario,
    );
  }

  void approveOrder(String orderId) {
    final targetIndex = state.orders.indexWhere((o) => o.id == orderId);
    if (targetIndex < 0) return;
    final order = state.orders[targetIndex];
    if (order.status == AutonomousOrderStatus.approved) return;

    final updatedOrders = [...state.orders];
    updatedOrders[targetIndex] =
        order.copyWith(status: AutonomousOrderStatus.approved);

    final updatedNodes = state.nodes.map((node) {
      if (node.id == order.sourceNodeId) {
        final next = node.currentUnits - order.units;
        return node.copyWith(currentUnits: next < 0 ? 0 : next);
      }
      if (node.id == order.targetNodeId) {
        return node.copyWith(currentUnits: node.currentUnits + order.units);
      }
      return node;
    }).toList();

    state = DigitalTwinSnapshot(
      horizonHours: state.horizonHours,
      nodes: updatedNodes,
      edges: state.edges,
      orders: updatedOrders,
      scenario: state.scenario,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.digitalTwinOrderApproved,
          actorName: 'Ulusal Komuta Yetkilisi',
          actorRole: 'ministry',
          targetId: order.id,
          detail: order.directiveText,
        );
  }

  void postponeOrder(String orderId) {
    final updatedOrders = state.orders
        .map((o) => o.id == orderId
            ? o.copyWith(status: AutonomousOrderStatus.postponed)
            : o)
        .toList();
    state = DigitalTwinSnapshot(
      horizonHours: state.horizonHours,
      nodes: state.nodes,
      edges: state.edges,
      orders: updatedOrders,
      scenario: state.scenario,
    );
  }
}

final digitalTwinProvider =
    StateNotifierProvider<DigitalTwinNotifier, DigitalTwinSnapshot>((ref) {
  return DigitalTwinNotifier(ref);
});
