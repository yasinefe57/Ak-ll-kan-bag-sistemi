import '../models/fefo_models.dart';

/// FEFO (First-Expired, First-Out) sıralama ve fire önleme transfer motoru.
class FefoTransferEngine {
  FefoTransferEngine._();

  /// Üniteleri son kullanma tarihine göre artan sırada (en yakın SKT en üstte) sıralar.
  static List<HospitalFefoUnit> sortFefo(List<HospitalFefoUnit> units) {
    final sorted = [...units];
    sorted.sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
    return sorted;
  }

  /// Raf ömrü dolmak üzere olan (fire riski taşıyan) üniteler için
  /// yakındaki yoğun hastanelere acil transfer / takas önerileri üretir.
  static List<FefoTransferSuggestion> suggestTransfers({
    required List<HospitalFefoUnit> inventory,
    required List<NearbyHospitalDemand> nearbyHospitals,
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    final sorted = sortFefo(inventory);
    final suggestions = <FefoTransferSuggestion>[];

    for (final unit in sorted) {
      if (unit.transferProposed || !unit.isFireRiskAt(refNow)) continue;

      final matchingHospitals = nearbyHospitals
          .where((h) => h.urgentBloodGroups.contains(unit.bloodGroup))
          .toList()
        ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

      if (matchingHospitals.isEmpty) continue;

      final target = matchingHospitals.first;
      final remaining = unit.remainingDaysAt(refNow);
      final urgencyBonus = (10 - remaining).clamp(1, 10) * 8;
      final distanceBonus = (30 - target.distanceKm).clamp(0, 30).round();
      final score = (urgencyBonus + distanceBonus).clamp(50, 99);

      suggestions.add(
        FefoTransferSuggestion(
          unit: unit,
          targetHospital: target,
          remainingDays: remaining,
          priorityScore: score,
          reason:
              '${unit.componentType.label} (${unit.bloodGroup}) raf ömrüne $remaining gün kaldı • '
              '${target.hospitalName} (${target.distanceKm.toStringAsFixed(1)} km) acil ihtiyaç bildirdi.',
        ),
      );
    }

    suggestions.sort((a, b) => b.priorityScore.compareTo(a.priorityScore));
    return suggestions;
  }
}
