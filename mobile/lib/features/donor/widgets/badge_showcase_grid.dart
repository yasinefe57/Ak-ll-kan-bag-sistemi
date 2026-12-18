import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/donor_models.dart';

/// Gamification rozet vitrini (İlk Damla, Düzenli Bağışçı, Acil Kahraman, Hayat Kurtarıcı).
class BadgeShowcaseGrid extends StatelessWidget {
  const BadgeShowcaseGrid({
    super.key,
    required this.badges,
  });

  final List<DonorBadge> badges;

  IconData _resolveIcon(String iconKey) {
    switch (iconKey) {
      case 'first_drop':
        return Icons.water_drop;
      case 'regular':
        return Icons.workspace_premium;
      case 'emergency_hero':
        return Icons.bolt;
      case 'life_saver':
        return Icons.favorite;
      default:
        return Icons.emoji_events;
    }
  }

  @override
  Widget build(BuildContext context) {
    final earnedCount = badges.where((b) => b.earned).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Rozetlerim',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '$earnedCount / ${badges.length} kazanıldı',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 560 ? 4 : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: badges.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                childAspectRatio: 1.08,
              ),
              itemBuilder: (context, index) {
                final badge = badges[index];
                final accent = badge.earned
                    ? AppTheme.primaryRed
                    : AppTheme.slateMuted;

                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: badge.earned
                          ? AppTheme.primaryRed.withOpacity(0.45)
                          : AppTheme.borderLight,
                      width: badge.earned ? 1.5 : 1,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm + 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: accent.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _resolveIcon(badge.iconKey),
                                color: accent,
                                size: 22,
                              ),
                            ),
                            Icon(
                              badge.earned
                                  ? Icons.verified
                                  : Icons.lock_outline,
                              size: 18,
                              color: badge.earned
                                  ? AppTheme.successGreen
                                  : AppTheme.slateMuted,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          badge.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: badge.earned
                                ? AppTheme.darkNavy
                                : AppTheme.slateMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Expanded(
                          child: Text(
                            badge.description,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.slateMuted,
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: badge.progressRatio,
                            minHeight: 6,
                            backgroundColor: AppTheme.borderLight,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              badge.earned
                                  ? AppTheme.successGreen
                                  : AppTheme.darkNavy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
