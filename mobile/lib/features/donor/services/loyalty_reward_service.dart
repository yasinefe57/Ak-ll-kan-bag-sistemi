import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../models/loyalty_reward_models.dart';

/// Sağlık & Sosyal Teşvik Puanı (Sadakat Ekosistemi) ve QR Kupon servisi.
class LoyaltyRewardNotifier extends StateNotifier<LoyaltyRewardsState> {
  LoyaltyRewardNotifier(this._ref) : super(_initialState());

  final Ref _ref;

  static LoyaltyRewardsState _initialState() {
    final now = DateTime.now();
    return LoyaltyRewardsState(
      pointsBalance: 370,
      offers: const [
        LoyaltyRewardOffer(
          id: 'offer-checkup-annual',
          title: 'Ücretsiz Yıllık Check-Up',
          partnerName: 'Kamu & Anlaşmalı Hastane Ağı (Simülasyon)',
          description:
              'Tam kan sayımı, ferritin, biyokimya ve EKG dahil yıllık koruyucu sağlık taraması.',
          category: RewardCategory.health,
          costPoints: 300,
        ),
        LoyaltyRewardOffer(
          id: 'offer-health-insurance',
          title: 'Tamamlayıcı Sağlık Sigortası %20 İndirimi',
          partnerName: 'Kamu / Sponsor Sigorta Konsorsiyumu (Simülasyon)',
          description:
              'Düzenli kan bağışçılarına özel yıllık poliçe yenilemelerinde %20 teşvik indirimi.',
          category: RewardCategory.insurance,
          costPoints: 450,
        ),
        LoyaltyRewardOffer(
          id: 'offer-culture-transport',
          title: 'Kültür / Müze Kartı & Toplu Ulaşım Teşvik Kuponu',
          partnerName: 'Kültür & Büyükşehir Ulaşım İş Birliği (Simülasyon)',
          description:
              '1 yıllık müze giriş kartı veya 30 binişlik toplu ulaşım sosyal teşvik paketi.',
          category: RewardCategory.cultureTransport,
          costPoints: 200,
        ),
      ],
      transactions: [
        PointsTransaction(
          id: 'tx-3',
          title: 'Aferez / Trombosit Bağışı',
          pointsDelta: 150,
          createdAt: now.subtract(const Duration(days: 12)),
        ),
        PointsTransaction(
          id: 'tx-2',
          title: 'Plazma Bağışı',
          pointsDelta: 120,
          createdAt: now.subtract(const Duration(days: 45)),
        ),
        PointsTransaction(
          id: 'tx-1',
          title: 'Tam Kan Bağışı',
          pointsDelta: 100,
          createdAt: now.subtract(const Duration(days: 92)),
        ),
      ],
      coupons: const [],
    );
  }

  /// Bağış türüne göre teşvik puanı ekler.
  void awardPointsForDonation(IncentiveDonationType type) {
    final now = DateTime.now();
    final tx = PointsTransaction(
      id: 'tx-${now.microsecondsSinceEpoch}',
      title: type.label,
      pointsDelta: type.points,
      createdAt: now,
    );
    state = state.copyWith(
      pointsBalance: state.pointsBalance + type.points,
      transactions: [tx, ...state.transactions].take(20).toList(),
      lastStatusMessage:
          '${type.label} için +${type.points} teşvik puanı hesabınıza eklendi.',
      clearError: true,
    );
  }

  void selectCategory(RewardCategory category) {
    state = state.copyWith(selectedCategory: category, clearError: true);
  }

  /// Yeterli puan varsa benzersiz QR kodlu kupon üretir; yetersizse engeller.
  RedeemedCoupon? redeemOffer(
    String offerId, {
    String actorName = 'Gönüllü Bağışçı',
  }) {
    final offerIndex = state.offers.indexWhere((o) => o.id == offerId);
    if (offerIndex == -1) {
      state = state.copyWith(lastError: 'Seçilen avantaj bulunamadı.');
      return null;
    }
    final offer = state.offers[offerIndex];
    if (state.pointsBalance < offer.costPoints) {
      final missing = offer.costPoints - state.pointsBalance;
      state = state.copyWith(
        lastError:
            'Yetersiz teşvik puanı. "${offer.title}" için $missing puan daha gerekiyor.',
        clearStatus: true,
      );
      return null;
    }

    final now = DateTime.now();
    final seq = state.couponSequence;
    final code = 'KPN-2026-${seq.toString().padLeft(4, '0')}';
    // KVKK gereği QR verisi donör PII içermez, yalnızca anonim kupon kodu taşır.
    final qrPayload = 'KANBAGISI|COUPON|$code|${offer.id}';

    final coupon = RedeemedCoupon(
      couponCode: code,
      offerId: offer.id,
      offerTitle: offer.title,
      partnerName: offer.partnerName,
      pointsSpent: offer.costPoints,
      issuedAt: now,
      expiresAt: now.add(const Duration(days: 90)),
      qrPayload: qrPayload,
    );

    final tx = PointsTransaction(
      id: 'tx-redeem-${now.microsecondsSinceEpoch}',
      title: 'Kupon Talebi: ${offer.title}',
      pointsDelta: -offer.costPoints,
      createdAt: now,
    );

    state = state.copyWith(
      pointsBalance: state.pointsBalance - offer.costPoints,
      transactions: [tx, ...state.transactions].take(20).toList(),
      coupons: [coupon, ...state.coupons],
      couponSequence: seq + 1,
      lastStatusMessage:
          'QR kodlu kuponunuz ($code) oluşturuldu. Anlaşmalı noktada okutabilirsiniz.',
      clearError: true,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.loyaltyCouponRedeemed,
          actorName: actorName,
          actorRole: 'donor',
          targetId: code,
          detail: '${offer.title} (${offer.costPoints} puan) kuponu üretildi.',
        );

    return coupon;
  }

  void markCouponUsed(String couponCode) {
    state = state.copyWith(
      coupons: [
        for (final c in state.coupons)
          if (c.couponCode == couponCode) c.copyWith(isUsed: true) else c,
      ],
      lastStatusMessage: '$couponCode kuponu kullanıldı olarak işaretlendi.',
      clearError: true,
    );
  }
}

final loyaltyRewardProvider =
    StateNotifierProvider<LoyaltyRewardNotifier, LoyaltyRewardsState>((ref) {
  return LoyaltyRewardNotifier(ref);
});
