import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/loyalty_reward_models.dart';
import '../services/loyalty_reward_service.dart';

/// Faz V2-16: Sağlık & Sosyal Teşvik Puanı (Sadakat Ekosistemi) Paneli.
/// Donör profili içinde lazy-loaded sekme olarak yüklenir; Riverpod `select` kullanır.
class LoyaltyRewardsPanel extends ConsumerWidget {
  const LoyaltyRewardsPanel({
    super.key,
    this.actorRole = 'donor',
    this.donorName = 'Gönüllü Bağışçı',
  });

  final String actorRole;
  final String donorName;

  bool get _hasAccess => actorRole == 'donor' || actorRole == 'ambassador';

  void _showCouponQrModal(
    BuildContext context,
    WidgetRef ref,
    RedeemedCoupon coupon,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('loyalty_qr_coupon_dialog'),
        title: Row(
          children: [
            const Icon(Icons.qr_code_2_rounded, color: AppTheme.primaryRed),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                coupon.offerTitle,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5DCE0), width: 1.5),
                ),
                child: SizedBox(
                  width: 148,
                  height: 148,
                  child: CustomPaint(
                    painter: _DeterministicQrPainter(coupon.qrPayload),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                coupon.couponCode,
                key: const Key('loyalty_modal_coupon_code'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.primaryRedDark,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                coupon.partnerName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.slateMuted,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Geçerlilik: ${coupon.expiresAt.day.toString().padLeft(2, '0')}.${coupon.expiresAt.month.toString().padLeft(2, '0')}.${coupon.expiresAt.year} • ${coupon.pointsSpent} puan',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'KVKK: QR kod yalnızca anonim kupon kimliğini içerir, kişisel sağlık veya iletişim verisi taşımaz.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: AppTheme.slateMuted),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: coupon.couponCode));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  backgroundColor: AppTheme.successGreen,
                  content: Text('Kupon kodu kopyalandı: ${coupon.couponCode}'),
                ),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Kodu Kopyala'),
          ),
          if (!coupon.isUsed)
            TextButton(
              onPressed: () {
                ref
                    .read(loyaltyRewardProvider.notifier)
                    .markCouponUsed(coupon.couponCode);
                Navigator.of(ctx).pop();
              },
              child: const Text('Kullanıldı İşaretle'),
            ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_hasAccess) {
      return Container(
        key: const Key('loyalty_rbac_denied'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryRed),
        ),
        child: const Row(
          children: [
            Icon(Icons.lock_outline, color: AppTheme.primaryRedDark),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Teşvik Puanı ve Avantajlar yalnızca Bağışçı / Elçi rollerine açıktır.',
                style: TextStyle(
                  color: AppTheme.primaryRedDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final pointsBalance = ref.watch(
      loyaltyRewardProvider.select((s) => s.pointsBalance),
    );
    final selectedCategory = ref.watch(
      loyaltyRewardProvider.select((s) => s.selectedCategory),
    );
    final filteredOffers = ref.watch(
      loyaltyRewardProvider.select((s) => s.filteredOffers),
    );
    final coupons = ref.watch(
      loyaltyRewardProvider.select((s) => s.coupons),
    );
    final transactions = ref.watch(
      loyaltyRewardProvider.select((s) => s.transactions),
    );
    final lastError = ref.watch(
      loyaltyRewardProvider.select((s) => s.lastError),
    );
    final lastStatus = ref.watch(
      loyaltyRewardProvider.select((s) => s.lastStatusMessage),
    );

    return Column(
      key: const Key('loyalty_rewards_panel_root'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Toplam Puan Bakiyesi Kartı
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6B0B1D), Color(0xFF2B040C)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0x33FFFFFF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.card_giftcard_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sağlık & Sosyal Teşvik Puanı',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Toplam Bakiye: $pointsBalance Puan',
                          key: const Key('loyalty_points_balance_text'),
                          style: const TextStyle(
                            color: Color(0xFFFFE6A3),
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Bağış Türüne Göre Puan Kazanımı (Simülasyon):',
                style: TextStyle(
                  color: Color(0xFFEAD4D9),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final type in IncentiveDonationType.values)
                    ActionChip(
                      key: Key('loyalty_award_${type.name}'),
                      backgroundColor: const Color(0x26FFFFFF),
                      side: const BorderSide(color: Color(0x55FFFFFF)),
                      label: Text(
                        '${type.label.split(' ').first} +${type.points}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () => ref
                          .read(loyaltyRewardProvider.notifier)
                          .awardPointsForDonation(type),
                    ),
                ],
              ),
            ],
          ),
        ),

        if (lastError != null) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('loyalty_error_banner'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.primaryRed),
            ),
            child: Text(
              lastError,
              style: const TextStyle(
                color: AppTheme.primaryRedDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
        if (lastStatus != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Text(
              lastStatus,
              style: const TextStyle(
                color: AppTheme.successGreen,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],

        const SizedBox(height: 12),
        // Kategori Filtreleri
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final cat in RewardCategory.values)
              ChoiceChip(
                key: Key('loyalty_cat_${cat.name}'),
                label: Text(cat.label),
                selected: selectedCategory == cat,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: selectedCategory == cat
                      ? Colors.white
                      : AppTheme.darkNavy,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
                onSelected: (_) => ref
                    .read(loyaltyRewardProvider.notifier)
                    .selectCategory(cat),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Avantaj Kataloğu Kartları
        for (final offer in filteredOffers) ...[
          Card(
            key: Key('loyalty_offer_${offer.id}'),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              offer.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              offer.partnerName,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.slateMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRed.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${offer.costPoints} Puan',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            color: AppTheme.primaryRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    offer.description,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.slateMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton.icon(
                      key: Key('loyalty_redeem_${offer.id}'),
                      onPressed: () {
                        final coupon = ref
                            .read(loyaltyRewardProvider.notifier)
                            .redeemOffer(offer.id, actorName: donorName);
                        if (coupon != null && context.mounted) {
                          _showCouponQrModal(context, ref, coupon);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: pointsBalance >= offer.costPoints
                            ? AppTheme.primaryRed
                            : const Color(0xFF94A3B8),
                      ),
                      icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                      label: Text(
                        pointsBalance >= offer.costPoints
                            ? 'QR Kodlu Kupon Talep Et'
                            : 'Puan Yetersiz (${offer.costPoints - pointsBalance} eksik)',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // Aktif & Kullanılmış Kupon Geçmişi
        if (coupons.isNotEmpty) ...[
          const SizedBox(height: 6),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kuponlarım (Aktif / Kullanılmış)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  for (final c in coupons)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.confirmation_number_outlined,
                        color: c.isUsed
                            ? AppTheme.slateMuted
                            : AppTheme.successGreen,
                      ),
                      title: Text(
                        '${c.offerTitle} (${c.couponCode})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        c.isUsed ? 'Kullanıldı' : 'Aktif • QR Göster',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: c.isUsed
                              ? AppTheme.slateMuted
                              : AppTheme.successGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      trailing: OutlinedButton(
                        onPressed: () => _showCouponQrModal(context, ref, c),
                        child: const Text('QR'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],

        // Son Puan Hareketleri
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Son Puan Hareketleri',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 8),
                for (final tx in transactions.take(6))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(
                          tx.isCredit
                              ? Icons.arrow_upward_rounded
                              : Icons.arrow_downward_rounded,
                          size: 16,
                          color: tx.isCredit
                              ? AppTheme.successGreen
                              : AppTheme.primaryRed,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tx.title,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          tx.isCredit
                              ? '+${tx.pointsDelta} puan'
                              : '${tx.pointsDelta} puan',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: tx.isCredit
                                ? AppTheme.successGreen
                                : AppTheme.primaryRed,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Dış paket gerektirmeyen deterministik QR görsel matrisi (Web + Android APK uyumlu).
class _DeterministicQrPainter extends CustomPainter {
  const _DeterministicQrPainter(this.payload);

  final String payload;

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 15;
    final cell = size.width / grid;
    final darkPaint = Paint()..color = const Color(0xFF221419);

    var seed = 0;
    for (final codeUnit in payload.codeUnits) {
      seed = ((seed * 31) + codeUnit) & 0x7fffffff;
    }

    bool isFinder(int r, int c) {
      final topLeft = r < 4 && c < 4;
      final topRight = r < 4 && c >= grid - 4;
      final bottomLeft = r >= grid - 4 && c < 4;
      return topLeft || topRight || bottomLeft;
    }

    for (var r = 0; r < grid; r++) {
      for (var c = 0; c < grid; c++) {
        bool fill;
        if (isFinder(r, c)) {
          final lr = r >= grid - 4 ? r - (grid - 4) : r;
          final lc = c >= grid - 4 ? c - (grid - 4) : c;
          fill = lr == 0 ||
              lr == 3 ||
              lc == 0 ||
              lc == 3 ||
              (lr >= 1 && lr <= 2 && lc >= 1 && lc <= 2);
        } else {
          final hash = (seed ^ (r * 73 + c * 137)) & 0xFF;
          fill = hash % 2 == 0;
        }
        if (fill) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell - 0.5, cell - 0.5),
            darkPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DeterministicQrPainter oldDelegate) {
    return oldDelegate.payload != payload;
  }
}
