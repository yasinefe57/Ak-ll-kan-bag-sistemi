import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/digital_twin_models.dart';
import '../services/digital_twin_service.dart';

/// Komuta Merkezi — Ulusal Kan Tedarik Zinciri Canlı Dijital İkiz &
/// Otonom Dengeleme Paneli (Lazy-loaded).
class DigitalTwinPanel extends ConsumerStatefulWidget {
  const DigitalTwinPanel({super.key});

  @override
  ConsumerState<DigitalTwinPanel> createState() => _DigitalTwinPanelState();
}

class _DigitalTwinPanelState extends ConsumerState<DigitalTwinPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flowCtrl;

  @override
  void initState() {
    super.initState();
    _flowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void dispose() {
    _flowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(digitalTwinProvider);
    final notifier = ref.read(digitalTwinProvider.notifier);
    final activeApprovedOrders = snapshot.orders
        .where((o) => o.status == AutonomousOrderStatus.approved)
        .toList();

    if (activeApprovedOrders.isNotEmpty && !_flowCtrl.isAnimating) {
      _flowCtrl.repeat();
    } else if (activeApprovedOrders.isEmpty && _flowCtrl.isAnimating) {
      _flowCtrl.stop();
      _flowCtrl.value = 0.0;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const Key('digital_twin_header_card'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryRed.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.hub_outlined,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Canlı Dijital İkiz & Otonom Dengeleme',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'BKM, bölge lab, hastane, raf ömrü bozulma hızı ve What-If kriz simülasyonu',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.slateMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Tahmin Ufku:',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    for (final h in const [24, 48, 72])
                      ChoiceChip(
                        key: Key('twin_horizon_${h}h'),
                        label: Text('$h Saat'),
                        selected: snapshot.horizonHours == h,
                        onSelected: (_) => notifier.setHorizonHours(h),
                        selectedColor:
                            AppTheme.primaryRed.withValues(alpha: 0.14),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _metricChip(
                      'İzlenen Düğüm',
                      '${snapshot.nodes.length}',
                      AppTheme.darkNavy,
                    ),
                    _metricChip(
                      'Darboğaz Riski (${snapshot.horizonHours}s)',
                      '${snapshot.bottleneckCount} Şehir',
                      snapshot.bottleneckCount > 0
                          ? AppTheme.primaryRed
                          : AppTheme.successGreen,
                    ),
                    _metricChip(
                      'Otonom Emir',
                      '${snapshot.pendingOrderCount} Bekleyen / ${snapshot.approvedOrderCount} Sevkiyatta',
                      snapshot.approvedOrderCount > 0
                          ? AppTheme.successGreen
                          : AppTheme.warningAmber,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Kriz Senaryosu Seçici (What-If Simülasyonu) + Etkileşimli Akış Topolojisi
        Card(
          key: const Key('digital_twin_flow_map'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kriz Senaryosu Seçici (What-If Simülasyonu)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkNavy,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final sc in DigitalTwinScenario.values)
                      ChoiceChip(
                        key: Key('twin_scenario_${sc.name}'),
                        label: Text(
                          sc.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: snapshot.scenario == sc
                                ? Colors.white
                                : AppTheme.darkNavy,
                          ),
                        ),
                        selected: snapshot.scenario == sc,
                        selectedColor: sc == DigitalTwinScenario.normal
                            ? AppTheme.darkNavy
                            : AppTheme.primaryRed,
                        onSelected: (_) => notifier.setScenario(sc),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Ulusal Tedarik Zinciri Akış Topolojisi',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (activeApprovedOrders.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: AppTheme.successGreen),
                        ),
                        child: Text(
                          '${activeApprovedOrders.length} Aktif Yeşil Rota',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.successGreen,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 220,
                  width: double.infinity,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: _flowCtrl,
                                builder: (context, _) {
                                  return CustomPaint(
                                    painter: _DigitalTwinTopologyPainter(
                                      nodes: snapshot.nodes,
                                      edges: snapshot.edges,
                                      activeOrders: activeApprovedOrders,
                                      horizonHours: snapshot.horizonHours,
                                      scenario: snapshot.scenario,
                                      flowProgress: _flowCtrl.value,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          for (final node in snapshot.nodes)
                            Positioned(
                              left: (node.normX * constraints.maxWidth - 48)
                                  .clamp(4.0, constraints.maxWidth - 108),
                              top: (node.normY * constraints.maxHeight - 24)
                                  .clamp(4.0, constraints.maxHeight - 54),
                              child: _NodePill(
                                node: node,
                                horizonHours: snapshot.horizonHours,
                                scenario: snapshot.scenario,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Otonom Lojistik Emirleri
        const Text(
          'Otonom Lojistik Emirleri (Tek Tıkla Onay)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (snapshot.orders.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Seçili tahmin ufkunda kritik darboğaz tespit edilmedi.',
                style: TextStyle(fontSize: 13, color: AppTheme.slateMuted),
              ),
            ),
          )
        else
          for (final order in snapshot.orders)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                key: Key('twin_order_${order.id}'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: order.status == AutonomousOrderStatus.approved
                        ? AppTheme.successGreen
                        : AppTheme.borderLight,
                    width:
                        order.status == AutonomousOrderStatus.approved ? 1.5 : 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            order.status == AutonomousOrderStatus.approved
                                ? Icons.check_circle_outline
                                : Icons.local_shipping_outlined,
                            color:
                                order.status == AutonomousOrderStatus.approved
                                    ? AppTheme.successGreen
                                    : AppTheme.primaryRed,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              order.directiveText,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${order.reasonSummary} • Tahmini Varış: ${order.etaHours.toStringAsFixed(1)} saat',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Chip(
                            backgroundColor:
                                order.status == AutonomousOrderStatus.approved
                                    ? const Color(0xFFECFDF5)
                                    : null,
                            side: order.status == AutonomousOrderStatus.approved
                                ? const BorderSide(color: AppTheme.successGreen)
                                : null,
                            label: Text(
                              order.status.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: order.status ==
                                        AutonomousOrderStatus.approved
                                    ? AppTheme.successGreen
                                    : AppTheme.darkNavy,
                              ),
                            ),
                          ),
                          if (order.status == AutonomousOrderStatus.pending)
                            ElevatedButton.icon(
                              key: Key('twin_approve_${order.id}'),
                              onPressed: () {
                                notifier.approveOrder(order.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppTheme.successGreen,
                                    content: Text(
                                      'Sevkiyatta: ${order.sourceCity} → ${order.targetCity} (${order.units} ünite ${order.bloodGroup}). Topoloji ve hedef stok güncellendi.',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.bolt_outlined, size: 18),
                              label: const Text('Tek Tıkla Onayla & Sevk Et'),
                            ),
                          if (order.status == AutonomousOrderStatus.pending)
                            OutlinedButton(
                              onPressed: () =>
                                  notifier.postponeOrder(order.id),
                              child: const Text('Ertele'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }

  Widget _metricChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppTheme.slateMuted),
          ),
        ],
      ),
    );
  }
}

class _NodePill extends StatelessWidget {
  const _NodePill({
    required this.node,
    required this.horizonHours,
    required this.scenario,
  });

  final DigitalTwinNode node;
  final int horizonHours;
  final DigitalTwinScenario scenario;

  @override
  Widget build(BuildContext context) {
    final isBottleneck =
        node.willBottleneckIn(horizonHours, scenario: scenario);
    final color = isBottleneck ? AppTheme.primaryRed : AppTheme.successGreen;
    final projected =
        node.projectedUnitsAfter(horizonHours, scenario: scenario);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      key: Key('twin_node_pill_${node.id}'),
      width: 102,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color, width: isBottleneck ? 1.8 : 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${node.city} (${node.bloodGroup})',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            '${node.currentUnits}→${projected}ü • ${node.shelfLifeDecayPerHourPercent}%/s',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9.5, color: AppTheme.darkNavy),
          ),
        ],
      ),
    );
  }
}

class _DigitalTwinTopologyPainter extends CustomPainter {
  _DigitalTwinTopologyPainter({
    required this.nodes,
    required this.edges,
    required this.activeOrders,
    required this.horizonHours,
    required this.scenario,
    required this.flowProgress,
  });

  final List<DigitalTwinNode> nodes;
  final List<DigitalTwinEdge> edges;
  final List<AutonomousLogisticsOrder> activeOrders;
  final int horizonHours;
  final DigitalTwinScenario scenario;
  final double flowProgress;

  bool _isOrderActiveBetween(String a, String b) {
    return activeOrders.any(
      (o) =>
          (o.sourceNodeId == a && o.targetNodeId == b) ||
          (o.sourceNodeId == b && o.targetNodeId == a),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..color = const Color(0xFFF9F7FA)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      bgPaint,
    );

    final nodeById = {for (final n in nodes) n.id: n};

    // 1. Statik tedarik zinciri bağlantıları
    for (final edge in edges) {
      final from = nodeById[edge.fromNodeId];
      final to = nodeById[edge.toNodeId];
      if (from == null || to == null) continue;

      final p1 = Offset(from.normX * size.width, from.normY * size.height);
      final p2 = Offset(to.normX * size.width, to.normY * size.height);

      final isActive = _isOrderActiveBetween(edge.fromNodeId, edge.toNodeId);
      if (isActive) continue; // Aktif sevkiyat çizgisi aşağıda yeşil ve hareketli çizilir

      final isDelayed = edge.condition != WeatherTrafficCondition.clear ||
          scenario == DigitalTwinScenario.winterStorm;
      final linePaint = Paint()
        ..color = isDelayed
            ? AppTheme.warningAmber.withValues(alpha: 0.7)
            : AppTheme.darkNavy.withValues(alpha: 0.25)
        ..strokeWidth = isDelayed ? 2.2 : 1.6;
      canvas.drawLine(p1, p2, linePaint);
    }

    // 2. Onaylanmış ("Sevkiyatta") otonom emirlerin yeşil hareketli bağlantı çizgileri
    final activeLinePaint = Paint()
      ..color = AppTheme.successGreen
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final pulseDotPaint = Paint()
      ..color = AppTheme.successGreen
      ..style = PaintingStyle.fill;
    final haloPaint = Paint()
      ..color = AppTheme.successGreen.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;

    for (final order in activeOrders) {
      final from = nodeById[order.sourceNodeId];
      final to = nodeById[order.targetNodeId];
      if (from == null || to == null) continue;

      final p1 = Offset(from.normX * size.width, from.normY * size.height);
      final p2 = Offset(to.normX * size.width, to.normY * size.height);

      canvas.drawLine(p1, p2, activeLinePaint);

      // Hareketli akış noktası (kaynak -> hedef yönünde)
      final dotPos = Offset(
        p1.dx + (p2.dx - p1.dx) * flowProgress,
        p1.dy + (p2.dy - p1.dy) * flowProgress,
      );
      canvas.drawCircle(dotPos, 7.5, haloPaint);
      canvas.drawCircle(dotPos, 4.2, pulseDotPaint);

      // Yön oku
      final angle = math.atan2(p2.dy - p1.dy, p2.dx - p1.dx);
      final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
      const arrowLen = 8.0;
      final a1 = Offset(
        mid.dx - arrowLen * math.cos(angle - 0.5),
        mid.dy - arrowLen * math.sin(angle - 0.5),
      );
      final a2 = Offset(
        mid.dx - arrowLen * math.cos(angle + 0.5),
        mid.dy - arrowLen * math.sin(angle + 0.5),
      );
      canvas.drawLine(mid, a1, activeLinePaint);
      canvas.drawLine(mid, a2, activeLinePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DigitalTwinTopologyPainter oldDelegate) {
    return oldDelegate.horizonHours != horizonHours ||
        oldDelegate.nodes != nodes ||
        oldDelegate.scenario != scenario ||
        oldDelegate.activeOrders.length != activeOrders.length ||
        (activeOrders.isNotEmpty && oldDelegate.flowProgress != flowProgress);
  }
}
