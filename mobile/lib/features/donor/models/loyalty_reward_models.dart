/// Faz V2-16: Sağlık & Sosyal Teşvik Puanı (Sadakat Ekosistemi) modelleri.
enum IncentiveDonationType {
  wholeBlood('Tam Kan Bağışı', 100),
  apheresis('Aferez / Trombosit Bağışı', 150),
  plasma('Plazma Bağışı', 120),
  stemCell('Kök Hücre Bağışı', 250);

  const IncentiveDonationType(this.label, this.points);

  final String label;
  final int points;
}

enum RewardCategory {
  all('Tümü'),
  health('Sağlık'),
  insurance('Sigorta'),
  cultureTransport('Kültür & Ulaşım');

  const RewardCategory(this.label);

  final String label;
}

class LoyaltyRewardOffer {
  const LoyaltyRewardOffer({
    required this.id,
    required this.title,
    required this.partnerName,
    required this.description,
    required this.category,
    required this.costPoints,
  });

  final String id;
  final String title;
  final String partnerName;
  final String description;
  final RewardCategory category;
  final int costPoints;
}

class PointsTransaction {
  const PointsTransaction({
    required this.id,
    required this.title,
    required this.pointsDelta,
    required this.createdAt,
  });

  final String id;
  final String title;
  final int pointsDelta;
  final DateTime createdAt;

  bool get isCredit => pointsDelta >= 0;
}

class RedeemedCoupon {
  const RedeemedCoupon({
    required this.couponCode,
    required this.offerId,
    required this.offerTitle,
    required this.partnerName,
    required this.pointsSpent,
    required this.issuedAt,
    required this.expiresAt,
    required this.qrPayload,
    this.isUsed = false,
  });

  final String couponCode;
  final String offerId;
  final String offerTitle;
  final String partnerName;
  final int pointsSpent;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final String qrPayload;
  final bool isUsed;

  RedeemedCoupon copyWith({bool? isUsed}) {
    return RedeemedCoupon(
      couponCode: couponCode,
      offerId: offerId,
      offerTitle: offerTitle,
      partnerName: partnerName,
      pointsSpent: pointsSpent,
      issuedAt: issuedAt,
      expiresAt: expiresAt,
      qrPayload: qrPayload,
      isUsed: isUsed ?? this.isUsed,
    );
  }
}

class LoyaltyRewardsState {
  const LoyaltyRewardsState({
    required this.pointsBalance,
    required this.offers,
    required this.transactions,
    required this.coupons,
    this.selectedCategory = RewardCategory.all,
    this.couponSequence = 1001,
    this.lastStatusMessage,
    this.lastError,
  });

  final int pointsBalance;
  final List<LoyaltyRewardOffer> offers;
  final List<PointsTransaction> transactions;
  final List<RedeemedCoupon> coupons;
  final RewardCategory selectedCategory;
  final int couponSequence;
  final String? lastStatusMessage;
  final String? lastError;

  List<LoyaltyRewardOffer> get filteredOffers {
    if (selectedCategory == RewardCategory.all) return offers;
    return offers.where((o) => o.category == selectedCategory).toList();
  }

  LoyaltyRewardsState copyWith({
    int? pointsBalance,
    List<LoyaltyRewardOffer>? offers,
    List<PointsTransaction>? transactions,
    List<RedeemedCoupon>? coupons,
    RewardCategory? selectedCategory,
    int? couponSequence,
    String? lastStatusMessage,
    String? lastError,
    bool clearError = false,
    bool clearStatus = false,
  }) {
    return LoyaltyRewardsState(
      pointsBalance: pointsBalance ?? this.pointsBalance,
      offers: offers ?? this.offers,
      transactions: transactions ?? this.transactions,
      coupons: coupons ?? this.coupons,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      couponSequence: couponSequence ?? this.couponSequence,
      lastStatusMessage:
          clearStatus ? null : (lastStatusMessage ?? this.lastStatusMessage),
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}
