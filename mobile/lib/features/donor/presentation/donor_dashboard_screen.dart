import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state_card.dart';
import '../../../../core/widgets/skeleton_screen.dart';
import 'donor_provider.dart';
import 'widgets/badge_showcase_grid.dart';
import 'widgets/eligibility_countdown_card.dart';

class DonorDashboardScreen extends ConsumerWidget {
  const DonorDashboardScreen({super.key});

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(donorProvider.select((s) => s.isLoading));
    final errorMessage = ref.watch(donorProvider.select((s) => s.errorMessage));
    final profile = ref.watch(donorProvider.select((s) => s.profile));
    final badges = ref.watch(donorProvider.select((s) => s.badges));
    final history = ref.watch(donorProvider.select((s) => s.history));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bağışçı Paneli'),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: () =>
                ref.read(donorProvider.notifier).loadDashboard(forceRefresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading && profile == null
          ? const SkeletonScreen(itemCount: 4)
          : errorMessage != null && profile == null
              ? EmptyStateCard(
                  icon: Icons.error_outline,
                  title: 'Veriler Yüklenemedi',
                  message: errorMessage,
                  actionLabel: 'Tekrar Dene',
                  onAction: () => ref
                      .read(donorProvider.notifier)
                      .loadDashboard(forceRefresh: true),
                )
              : RefreshIndicator(
                  onRefresh: () => ref
                      .read(donorProvider.notifier)
                      .loadDashboard(forceRefresh: true),
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      if (profile != null) ...[
                        EligibilityCountdownCard(profile: profile),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      const Text(
                        'Rozetlerim',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      BadgeShowcaseGrid(badges: badges),
                      const SizedBox(height: AppSpacing.lg),
                      const Text(
                        'Bağış Geçmişi',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (history.isEmpty)
                        const EmptyStateCard(
                          icon: Icons.volunteer_activism_outlined,
                          title: 'Henüz Bağış Kaydın Yok',
                          message:
                              'İlk kan bağışını yaparak hem hayat kurtarabilir hem de ilk rozetini kazanabilirsin.',
                        )
                      else
                        ...history.map(
                          (item) => Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                            color: AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSpacing.sm + 4),
                              side: const BorderSide(color: AppColors.border),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    AppColors.primaryRed.withValues(alpha: 0.1),
                                child: const Icon(
                                  Icons.water_drop,
                                  color: AppColors.primaryRed,
                                ),
                              ),
                              title: Text(
                                item.hospitalName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '${_formatDate(item.donatedAt)} • ${item.units} Ünite (${item.bloodGroup})',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              trailing: Text(
                                item.status,
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
