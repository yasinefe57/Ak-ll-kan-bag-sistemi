import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/digital_twin_models.dart';
import '../services/digital_twin_service.dart';

/// Komuta Merkezi — Ulusal Kan Tedarik Zinciri Canlı Dijital İkiz &
/// Otonom Dengeleme Paneli (Lazy-loaded).
class DigitalTwinPanel extends ConsumerWidget {
  const DigitalTwinPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(digitalTwinProvider);
    final notifier = ref.read(digitalTwinProvider.notifier);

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
                            'BKM, bölge lab, hastane, raf ömrü bozulma hızı ve hava/trafik simülasyonu',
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
                const SizedBox(height: 12),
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
                      '${snapshot.pendingOrderCount} Bekleyen / ${snapshot.approvedOrderCount} Onaylı',
                      AppTheme.warningAmber,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Etkileşimli Akış Modeli (APK dostu hafif CustomPainter)
        Card(
          key: const Key('digital_twin_flow_map'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ulusal Tedarik Zinciri Akış Topolojisi',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 210,
                  width: double.infinity,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _DigitalTwinTopologyPainter(
                                nodes: snapshot.nodes,
                                edges: snapshot.edges,
                                horizonHours: snapshot.horizonHours,
                              ),
                            ),
                          ),
                          for (final node in snapshot.nodes)
                            Positioned(
                              left: (node.normX * constraints.maxWidth - 46)
                                  .clamp(4.0, constraints.maxWidth - 104),
                              top: (node.normY * constraints.maxHeight - 24)
                                  .clamp(4.0, constraints.maxHeight - 52),
                              child: _NodePill(
                                node: node,
                                horizonHours: snapshot.horizonHours,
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
                            label: Text(
                              order.status.label,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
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
                                      'Otonom emir onaylandı: ${order.sourceCity} → ${order.targetCity} (${order.units} ünite ${order.bloodGroup}).',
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
  const _NodePill({required this.node, required this.horizonHours});

  final DigitalTwinNode node;
  final int horizonHours;

  @override
  Widget build(BuildContext context) {
    final isBottleneck = node.willBottleneckIn(horizonHours);
    final color = isBottleneck ? AppTheme.primaryRed : AppTheme.successGreen;
    final projected = node.projectedUnitsAfter(horizonHours);

    return Container(
      width: 98,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color, width: 1.5),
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
    required this.horizonHours,
  });

  final List<DigitalTwinNode> nodes;
  final List<DigitalTwinEdge> edges;
  final int horizonHours;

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

    for (final edge in edges) {
      final from = nodeById[edge.fromNodeId];
      final to = nodeById[edge.toNodeId];
      if (from == null || to == null) continue;

      final p1 = Offset(from.normX * size.width, from.normY * size.height);
      final p2 = Offset(to.normX * size.width, to.normY * size.height);

      final isDelayed = edge.condition != WeatherTrafficCondition.clear;
      final linePaint = Paint()
        ..color = isDelayed
            ? AppTheme.warningAmber.withValues(alpha: 0.7)
            : AppTheme.darkNavy.withValues(alpha: 0.25)
        ..strokeWidth = isDelayed ? 2.4 : 1.6;
      canvas.drawLine(p1, p2, linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DigitalTwinTopologyPainter oldDelegate) {
    return oldDelegate.horizonHours != horizonHours ||
        oldDelegate.nodes != nodes;
  }
}
