/// Tıbbi bekleme süresi hesabı için bağışçı cinsiyeti (erkek: 90 gün, kadın: 120 gün).
enum DonorGender {
  male(90, 'Erkek'),
  female(120, 'Kadın');

  const DonorGender(this.cooldownDays, this.label);

  final int cooldownDays;
  final String label;
}

/// Geçmiş kan bağışı kaydı.
class DonationHistoryItem {
  const DonationHistoryItem({
    required this.id,
    required this.hospitalName,
    required this.approximateArea,
    required this.bloodGroup,
    required this.donatedAt,
    this.units = 1,
    this.isEmergencyResponse = false,
    this.isVerified = true,
  });

  final String id;
  final String hospitalName;
  final String approximateArea;
  final String bloodGroup;
  final DateTime donatedAt;
  final int units;
  final bool isEmergencyResponse;
  final bool isVerified;

  factory DonationHistoryItem.fromJson(Map<String, dynamic> json) {
    return DonationHistoryItem(
      id: json['id'].toString(),
      hospitalName: (json['hospital_name'] ?? 'Kan Bağışı Merkezi') as String,
      approximateArea:
          (json['approximate_area'] ?? 'Merkez Bölgesi') as String,
      bloodGroup: (json['blood_group'] ?? '0+') as String,
      donatedAt: DateTime.tryParse((json['donated_at'] ?? '') as String) ??
          DateTime.now(),
      units: (json['units'] as num?)?.toInt() ?? 1,
      isEmergencyResponse: (json['is_emergency_response'] as bool?) ?? false,
      isVerified: (json['is_verified'] as bool?) ?? true,
    );
  }
}

/// Gamification rozet modeli.
class DonorBadge {
  const DonorBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.iconKey,
    required this.earned,
    required this.currentProgress,
    required this.targetProgress,
    this.earnedAt,
  });

  final String id;
  final String title;
  final String description;
  final String iconKey;
  final bool earned;
  final int currentProgress;
  final int targetProgress;
  final DateTime? earnedAt;

  double get progressRatio =>
      targetProgress <= 0 ? 1.0 : (currentProgress / targetProgress).clamp(0.0, 1.0);
}

/// Bağışçı profil özeti ve 90/120 gün bekleme süresi hesaplayıcısı.
class DonorProfileSummary {
  const DonorProfileSummary({
    required this.donorName,
    required this.bloodGroup,
    required this.gender,
    required this.totalDonations,
    required this.emergencyDonations,
    this.lastDonationDate,
    this.trustScore = 100,
    this.noShowCount = 0,
    this.restrictedUntil,
  });

  final String donorName;
  final String bloodGroup;
  final DonorGender gender;
  final int totalDonations;
  final int emergencyDonations;
  final DateTime? lastDonationDate;

  /// Güven puanı (Başlangıç: 100, her gelmeme durumunda -25).
  final int trustScore;

  /// İptal etmeden randevuya gelmeme (no-show) sayısı.
  final int noShowCount;

  /// Üst üste 2 no-show sonrası 15 günlük online randevu kısıtlama bitiş tarihi.
  final DateTime? restrictedUntil;

  bool isOnlineAppointmentRestricted({DateTime? now}) =>
      noShowCount >= 2 ||
      (restrictedUntil != null &&
          restrictedUntil!.isAfter(now ?? DateTime.now()));

  int get requiredCooldownDays => gender.cooldownDays;

  /// Son bağış tarihine göre bir sonraki uygun tarih.
  DateTime? get nextEligibleDate =>
      lastDonationDate?.add(Duration(days: requiredCooldownDays));

  /// Kalan bekleme günü (uygunsa 0).
  int remainingCooldownDays({DateTime? now}) {
    final nextDate = nextEligibleDate;
    if (nextDate == null) return 0;
    final reference = now ?? DateTime.now();
    final diff = nextDate.difference(reference).inDays;
    return diff > 0 ? diff : 0;
  }

  /// Bağışçı tıbbi bekleme süresini tamamladı mı?
  bool isEligible({DateTime? now}) => remainingCooldownDays(now: now) == 0;

  /// Bekleme ilerleme oranı (0.0 -> 1.0). 1.0 olduğunda bağışa uygundur.
  double cooldownProgress({DateTime? now}) {
    final last = lastDonationDate;
    if (last == null) return 1.0;
    final reference = now ?? DateTime.now();
    final elapsedDays = reference.difference(last).inDays;
    if (elapsedDays <= 0) return 0.0;
    return (elapsedDays / requiredCooldownDays).clamp(0.0, 1.0);
  }

  /// Bağış sayılarına göre rozet listesini üretir.
  List<DonorBadge> evaluateBadges() {
    return [
      DonorBadge(
        id: 'badge-first-drop',
        title: 'İlk Damla',
        description: 'İlk kan bağışını tamamlayarak bir hayata umut oldun.',
        iconKey: 'first_drop',
        earned: totalDonations >= 1,
        currentProgress: totalDonations.clamp(0, 1),
        targetProgress: 1,
        earnedAt: totalDonations >= 1 ? lastDonationDate : null,
      ),
      DonorBadge(
        id: 'badge-regular-donor',
        title: 'Düzenli Bağışçı',
        description: 'En az 3 kez düzenli kan bağışı gerçekleştirdin.',
        iconKey: 'regular',
        earned: totalDonations >= 3,
        currentProgress: totalDonations.clamp(0, 3),
        targetProgress: 3,
        earnedAt: totalDonations >= 3 ? lastDonationDate : null,
      ),
      DonorBadge(
        id: 'badge-emergency-hero',
        title: 'Acil Kahraman',
        description: 'Acil bir kan çağrısına yanıt vererek bağış yaptın.',
        iconKey: 'emergency_hero',
        earned: emergencyDonations >= 1,
        currentProgress: emergencyDonations.clamp(0, 1),
        targetProgress: 1,
        earnedAt: emergencyDonations >= 1 ? lastDonationDate : null,
      ),
      DonorBadge(
        id: 'badge-life-saver',
        title: 'Hayat Kurtarıcı',
        description: '5 veya daha fazla kan bağışıyla topluma örnek oldun.',
        iconKey: 'life_saver',
        earned: totalDonations >= 5,
        currentProgress: totalDonations.clamp(0, 5),
        targetProgress: 5,
        earnedAt: totalDonations >= 5 ? lastDonationDate : null,
      ),
    ];
  }

  DonorProfileSummary copyWith({
    String? donorName,
    String? bloodGroup,
    DonorGender? gender,
    int? totalDonations,
    int? emergencyDonations,
    DateTime? lastDonationDate,
    int? trustScore,
    int? noShowCount,
    DateTime? restrictedUntil,
    bool clearRestriction = false,
  }) {
    return DonorProfileSummary(
      donorName: donorName ?? this.donorName,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      gender: gender ?? this.gender,
      totalDonations: totalDonations ?? this.totalDonations,
      emergencyDonations: emergencyDonations ?? this.emergencyDonations,
      lastDonationDate: lastDonationDate ?? this.lastDonationDate,
      trustScore: trustScore ?? this.trustScore,
      noShowCount: noShowCount ?? this.noShowCount,
      restrictedUntil:
          clearRestriction ? null : (restrictedUntil ?? this.restrictedUntil),
    );
  }
}
