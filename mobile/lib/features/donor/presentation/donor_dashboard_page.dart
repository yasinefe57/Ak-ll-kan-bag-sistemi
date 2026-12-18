import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/skeleton_widgets.dart';
import '../providers/donor_provider.dart';
import '../widgets/badge_showcase_grid.dart';
import '../widgets/cooldown_countdown_card.dart';
import '../widgets/donation_history_list.dart';

/// Bağışçı Paneli: 90/120 gün geri sayım, rozet sistemi ve bağış geçmişi.
/// Riverpod `select` ile yalnızca değişen bölümler yeniden render edilir.
class DonorDashboardPage extends ConsumerStatefulWidget {
  const DonorDashboardPage({
    super.key,
    this.onExploreMap,
  });

  final VoidCallback? onExploreMap;

  @override
  ConsumerState<DonorDashboardPage> createState() => _DonorDashboardPageState();
}

class _DonorDashboardPageState extends ConsumerState<DonorDashboardPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(donorDashboardProvider.notifier).loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(
      donorDashboardProvider.select((s) => s.isLoading),
    );
    final profile = ref.watch(
      donorDashboardProvider.select((s) => s.profile),
    );
    final badges = ref.watch(
      donorDashboardProvider.select((s) => s.badges),
    );
    final history = ref.watch(
      donorDashboardProvider.select((s) => s.history),
    );
    final errorMessage = ref.watch(
      donorDashboardProvider.select((s) => s.errorMessage),
    );

    if (isLoading && profile == null) {
      return const RequestListSkeleton(itemCount: 4);
    }

    if (profile == null) {
      return EmptyStateCard(
        icon: Icons.person_outline,
        title: 'Bağışçı Profili Yüklenemedi',
        description: errorMessage ??
            'Bağışçı bilgilerinize şu an ulaşılamıyor. Lütfen tekrar deneyin.',
        actionLabel: 'Yeniden Dene',
        onAction: () => ref
            .read(donorDashboardProvider.notifier)
            .loadDashboard(forceRefresh: true),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref
          .read(donorDashboardProvider.notifier)
          .loadDashboard(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          96,
        ),
        children: [
          CooldownCountdownCard(profile: profile),
          const SizedBox(height: AppSpacing.lg),
          BadgeShowcaseGrid(badges: badges),
          const SizedBox(height: AppSpacing.lg),
          DonationHistoryList(
            history: history,
            onExploreMap: widget.onExploreMap,
          ),
        ],
      ),
    );
  }
}
