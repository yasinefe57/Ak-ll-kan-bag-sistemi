import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class OfficialMedalTier {
  const OfficialMedalTier({
    required this.threshold,
    required this.title,
    required this.color,
  });

  final int threshold;
  final String title;
  final Color color;
}

const kOfficialMedalTiers = <OfficialMedalTier>[
  OfficialMedalTier(
    threshold: 10,
    title: 'Bronz Madalya',
    color: Color(0xFFB45309),
  ),
  OfficialMedalTier(
    threshold: 25,
    title: 'Gümüş Madalya',
    color: Color(0xFF64748B),
  ),
  OfficialMedalTier(
    threshold: 35,
    title: 'Altın Madalya',
    color: Color(0xFFD97706),
  ),
  OfficialMedalTier(
    threshold: 45,
    title: 'Plaket',
    color: AppTheme.primaryRed,
  ),
];

/// Türkiye resmi kan bağışı ödül basamakları (10 Bronz, 25 Gümüş, 35 Altın, 45 Plaket).
class OfficialMedalProgressCard extends StatelessWidget {
  const OfficialMedalProgressCard({
    super.key,
    required this.totalDonations,
  });

  final int totalDonations;

  @override
  Widget build(BuildContext context) {
    final nextTier = kOfficialMedalTiers
        .where((t) => totalDonations < t.threshold)
        .firstOrNull;
    final progress = (totalDonations / 45).clamp(0.0, 1.0);

    return Card(
      key: const Key('official_medal_progress_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.military_tech, color: AppTheme.primaryRed),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Resmi Madalya & Plaket İlerleme Durumu',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
                Text(
                  '$totalDonations / 45 Bağış',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: AppTheme.primaryRed,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 9,
                backgroundColor: AppTheme.backgroundLight,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppTheme.primaryRed),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              nextTier == null
                  ? 'Tebrikler! Tüm resmi madalya ve 45. bağış Plaket basamaklarına ulaştınız.'
                  : 'Sonraki ödül: ${nextTier.title} (${nextTier.threshold}. bağış) — ${nextTier.threshold - totalDonations} bağış kaldı.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.slateMuted,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tier in kOfficialMedalTiers)
                  _MedalStepChip(
                    tier: tier,
                    earned: totalDonations >= tier.threshold,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MedalStepChip extends StatelessWidget {
  const _MedalStepChip({required this.tier, required this.earned});

  final OfficialMedalTier tier;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: earned ? tier.color.withOpacity(0.12) : AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: earned ? tier.color : AppTheme.borderLight,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            earned ? Icons.verified : Icons.lock_outline,
            size: 15,
            color: earned ? tier.color : AppTheme.slateMuted,
          ),
          const SizedBox(width: 5),
          Text(
            '${tier.threshold}. ${tier.title}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: earned ? tier.color : AppTheme.slateMuted,
            ),
          ),
        ],
      ),
    );
  }
}
