import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/logistics_models.dart';

class LabRebalanceResult {
  const LabRebalanceResult({
    required this.fromLab,
    required this.toLab,
    required this.movedSamples,
  });

  final RegionalLabStatus fromLab;
  final RegionalLabStatus toLab;
  final int movedSamples;
}

class LabWorkloadNotifier extends StateNotifier<List<RegionalLabStatus>> {
  LabWorkloadNotifier()
      : super(const [
          RegionalLabStatus(
            id: 'lab-ist',
            city: 'İstanbul',
            labName: 'İstanbul Bölge NAT / ELISA Lab',
            loadPercent: 92,
            pendingSamples: 410,
            estimatedWaitMinutes: 115,
          ),
          RegionalLabStatus(
            id: 'lab-ank',
            city: 'Ankara',
            labName: 'Ankara Bölge NAT / ELISA Lab',
            loadPercent: 54,
            pendingSamples: 180,
            estimatedWaitMinutes: 35,
          ),
          RegionalLabStatus(
            id: 'lab-izm',
            city: 'İzmir',
            labName: 'İzmir Bölge NAT / ELISA Lab',
            loadPercent: 87,
            pendingSamples: 340,
            estimatedWaitMinutes: 95,
          ),
          RegionalLabStatus(
            id: 'lab-ada',
            city: 'Adana',
            labName: 'Adana Bölge NAT / ELISA Lab',
            loadPercent: 61,
            pendingSamples: 195,
            estimatedWaitMinutes: 45,
          ),
          RegionalLabStatus(
            id: 'lab-erz',
            city: 'Erzurum',
            labName: 'Erzurum Bölge NAT / ELISA Lab',
            loadPercent: 42,
            pendingSamples: 110,
            estimatedWaitMinutes: 25,
          ),
        ]);

  /// Darboğaz (>= %85) laboratuvardan en müsait komşu laboratuvara yük kaydırır.
  LabRebalanceResult? rebalanceFrom(String bottleneckLabId) {
    final source = state.where((l) => l.id == bottleneckLabId).firstOrNull;
    if (source == null || !source.isBottleneck) return null;

    final candidates = state.where((l) => l.id != bottleneckLabId).toList()
      ..sort((a, b) => a.loadPercent.compareTo(b.loadPercent));
    if (candidates.isEmpty) return null;

    final target = candidates.first;
    final movedSamples = (source.pendingSamples * 0.25).round().clamp(20, 150);

    final updatedSource = source.copyWith(
      loadPercent: (source.loadPercent - 22).clamp(25, 100),
      pendingSamples: (source.pendingSamples - movedSamples).clamp(0, 9999),
      estimatedWaitMinutes: (source.estimatedWaitMinutes - 45).clamp(15, 300),
    );
    final updatedTarget = target.copyWith(
      loadPercent: (target.loadPercent + 15).clamp(0, 95),
      pendingSamples: target.pendingSamples + movedSamples,
      estimatedWaitMinutes: target.estimatedWaitMinutes + 18,
    );

    state = [
      for (final lab in state)
        if (lab.id == source.id)
          updatedSource
        else if (lab.id == target.id)
          updatedTarget
        else
          lab,
    ];

    return LabRebalanceResult(
      fromLab: updatedSource,
      toLab: updatedTarget,
      movedSamples: movedSamples,
    );
  }
}

final labWorkloadProvider =
    StateNotifierProvider<LabWorkloadNotifier, List<RegionalLabStatus>>(
  (ref) => LabWorkloadNotifier(),
);
