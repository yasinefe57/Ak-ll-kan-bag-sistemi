import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/donor_models.dart';

class BadgeShowcaseGrid extends StatelessWidget {
  final List<DonorBadge> badges;

  const BadgeShowcaseGrid({
    super.key,
    required this.badges,
  });

  IconData _resolveIcon(String key) {
    switch (key) {
      case 'favorite':
        return Icons.favorite;
      case 'verified':
        return Icons.verified;
      case 'bolt':
        return Icons.bolt;
      case 'workspace_premium':
      default:
        return Icons.workspace_premium;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: badges.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
        childAspectRatio: 1.15,
      ),
      itemBuilder: (context, index) {
        final badge = badges[index];
        final activeColor =
            badge.isEarned ? AppColors.primaryRed : AppColors.textSecondary;

        return Card(
          elevation: 0,
          color: badge.isEarned
              ? AppColors.surface
              : AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.md),
            side: BorderSide(
              color: badge.isEarned
                  ? AppColors.primaryRed.withValues(alpha: 0.35)
                  : AppColors.border,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm + 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: activeColor.withValues(alpha: 0.12),
                      child: Icon(
                        _resolveIcon(badge.iconKey),
                        size: 20,
                        color: activeColor,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      badge.isEarned ? Icons.check_circle : Icons.lock_outline,
                      size: 18,
                      color: badge.isEarned
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  badge.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  badge.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                LinearProgressIndicator(
                  value: badge.progressRatio,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(4),
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation<Color>(activeColor),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
