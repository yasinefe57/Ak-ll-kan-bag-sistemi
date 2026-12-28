import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/logistics_models.dart';

class LabRebalanceResult {
  const LabRebalanceResult({
    required this.fromLab,
    required this.toLab,
    required this.movedSamples,
    this.avgWaitReductionMinutes = 0,
    this.summaryMessage = '',
  });

  final RegionalLabStatus fromLab;
  final RegionalLabStatus toLab;
  final int movedSamples;
  final int avgWaitReductionMinutes;
  final String summaryMessage;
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

  double _averageWait(List<RegionalLabStatus> list) {
    if (list.isEmpty) return 0;
    return list.fold<int>(0, (s, l) => s + l.estimatedWaitMinutes) /
        list.length;
  }

  /// Yoğun (%80+) bir laboratuvardaki fazla numuneleri en müsait düşük yoğunluklu
  /// laboratuvara (ör. Erzurum, Adana, Ankara) aktarır ve bekleme sürelerini yeniden hesaplar.
  LabRebalanceResult? rebalanceFrom(String bottleneckLabId) {
    final source = state.where((l) => l.id == bottleneckLabId).firstOrNull;
    if (source == null || !source.isBottleneck) return null;

    final candidates = state.where((l) => l.id != bottleneckLabId).toList()
      ..sort((a, b) => a.loadPercent.compareTo(b.loadPercent));
    if (candidates.isEmpty) return null;

    final prevAvgWait = _averageWait(state);
    final target = candidates.first;
    final movedSamples = (source.pendingSamples * 0.28).round().clamp(30, 160);
    final sourceLoadDrop = ((movedSamples / 4.5).round()).clamp(14, 26);
    final targetLoadGain = ((movedSamples / 6.5).round()).clamp(8, 18);
    final sourceWaitDrop = ((movedSamples * 0.42).round()).clamp(25, 55);
    final targetWaitGain = ((movedSamples * 0.12).round()).clamp(6, 18);

    final updatedSource = source.copyWith(
      loadPercent: (source.loadPercent - sourceLoadDrop).clamp(35, 100),
      pendingSamples: (source.pendingSamples - movedSamples).clamp(0, 9999),
      estimatedWaitMinutes:
          (source.estimatedWaitMinutes - sourceWaitDrop).clamp(15, 300),
    );
    final updatedTarget = target.copyWith(
      loadPercent: (target.loadPercent + targetLoadGain).clamp(0, 88),
      pendingSamples: target.pendingSamples + movedSamples,
      estimatedWaitMinutes: target.estimatedWaitMinutes + targetWaitGain,
    );

    final nextState = [
      for (final lab in state)
        if (lab.id == source.id)
          updatedSource
        else if (lab.id == target.id)
          updatedTarget
        else
          lab,
    ];

    final nextAvgWait = _averageWait(nextState);
    final waitReduction = (prevAvgWait - nextAvgWait).round().clamp(1, 120);

    state = nextState;

    return LabRebalanceResult(
      fromLab: updatedSource,
      toLab: updatedTarget,
      movedSamples: movedSamples,
      avgWaitReductionMinutes: waitReduction,
      summaryMessage:
          '$movedSamples numune düşük yoğunluklu laboratuvarlara (${updatedTarget.city}) aktarıldı, ortalama bekleme süresi $waitReduction dk azaldı.',
    );
  }

  /// Tüm yoğun (%80+) laboratuvarları tek tıkla düşük yoğunluklu laboratuvarlara dengeler.
  LabRebalanceResult? rebalanceAllBottlenecks() {
    final bottlenecks = state.where((l) => l.isBottleneck).toList();
    if (bottlenecks.isEmpty) return null;

    final prevAvgWait = _averageWait(state);
    var totalMoved = 0;
    RegionalLabStatus? lastFrom;
    RegionalLabStatus? lastTo;

    for (final b in bottlenecks) {
      final res = rebalanceFrom(b.id);
      if (res != null) {
        totalMoved += res.movedSamples;
        lastFrom = res.fromLab;
        lastTo = res.toLab;
      }
    }

    if (totalMoved == 0 || lastFrom == null || lastTo == null) return null;
    final nextAvgWait = _averageWait(state);
    final waitReduction = (prevAvgWait - nextAvgWait).round().clamp(1, 120);

    return LabRebalanceResult(
      fromLab: lastFrom,
      toLab: lastTo,
      movedSamples: totalMoved,
      avgWaitReductionMinutes: waitReduction,
      summaryMessage:
          '$totalMoved numune düşük yoğunluklu laboratuvarlara aktarıldı, ortalama bekleme süresi $waitReduction dk azaldı.',
    );
  }
}

final labWorkloadProvider =
    StateNotifierProvider<LabWorkloadNotifier, List<RegionalLabStatus>>(
  (ref) => LabWorkloadNotifier(),
);
