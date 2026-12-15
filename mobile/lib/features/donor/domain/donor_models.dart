class DonorProfile {
  final String fullName;
  final String bloodGroup;
  final int totalDonations;
  final DateTime? lastDonationDate;
  final int waitingPeriodDays; // 90 (erkek) veya 120 (kadın)

  const DonorProfile({
    required this.fullName,
    required this.bloodGroup,
    required this.totalDonations,
    this.lastDonationDate,
    this.waitingPeriodDays = 90,
  });

  int get remainingDays {
    if (lastDonationDate == null) return 0;
    final nextEligible =
        lastDonationDate!.add(Duration(days: waitingPeriodDays));
    final diff = nextEligible.difference(DateTime.now()).inDays;
    return diff > 0 ? diff : 0;
  }

  bool get isEligible => remainingDays == 0;

  double get eligibilityProgress {
    if (lastDonationDate == null || isEligible) return 1.0;
    final elapsed = waitingPeriodDays - remainingDays;
    return (elapsed / waitingPeriodDays).clamp(0.0, 1.0);
  }
}

class DonationHistoryItem {
  final String id;
  final String hospitalName;
  final String bloodGroup;
  final DateTime donatedAt;
  final int units;
  final String status;

  const DonationHistoryItem({
    required this.id,
    required this.hospitalName,
    required this.bloodGroup,
    required this.donatedAt,
    this.units = 1,
    this.status = 'Tamamlandı',
  });
}

class DonorBadge {
  final String id;
  final String title;
  final String description;
  final String iconKey;
  final bool isEarned;
  final DateTime? earnedAt;
  final int currentProgress;
  final int targetProgress;

  const DonorBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.iconKey,
    required this.isEarned,
    this.earnedAt,
    required this.currentProgress,
    required this.targetProgress,
  });

  double get progressRatio =>
      targetProgress == 0 ? 1.0 : (currentProgress / targetProgress).clamp(0.0, 1.0);
}
