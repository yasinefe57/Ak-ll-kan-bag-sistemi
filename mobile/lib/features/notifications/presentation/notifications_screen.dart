import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state_card.dart';
import '../../../../core/widgets/skeleton_screen.dart';
import '../domain/notification_models.dart';
import 'notifications_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading =
        ref.watch(notificationsProvider.select((s) => s.isLoading));
    final errorMessage =
        ref.watch(notificationsProvider.select((s) => s.errorMessage));
    final notifications =
        ref.watch(notificationsProvider.select((s) => s.notifications));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bildirim Merkezi'),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: () => ref
                .read(notificationsProvider.notifier)
                .loadNotifications(forceRefresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading && notifications.isEmpty
          ? const SkeletonScreen(itemCount: 3)
          : errorMessage != null && notifications.isEmpty
              ? EmptyStateCard(
                  icon: Icons.notifications_off_outlined,
                  title: 'Bildirimler Alınamadı',
                  message: errorMessage,
                  actionLabel: 'Tekrar Dene',
                  onAction: () => ref
                      .read(notificationsProvider.notifier)
                      .loadNotifications(forceRefresh: true),
                )
              : notifications.isEmpty
                  ? const EmptyStateCard(
                      icon: Icons.notifications_none,
                      title: 'Yeni Acil Çağrı Yok',
                      message:
                          'Yakınınızda kan grubunuza uygun acil bir çağrı olduğunda burada anında görüntülenecektir.',
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(notificationsProvider.notifier)
                          .loadNotifications(forceRefresh: true),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: notifications.length,
                        itemBuilder: (context, index) {
                          final item = notifications[index];
                          return _EmergencyNotificationCard(item: item);
                        },
                      ),
                    ),
    );
  }
}

class _EmergencyNotificationCard extends ConsumerWidget {
  final EmergencyNotification item;

  const _EmergencyNotificationCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPending = item.status == NotificationCallStatus.pending;
    final isAccepted = item.status == NotificationCallStatus.accepted;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.md),
        side: BorderSide(
          color: isPending
              ? AppColors.primaryRed.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryRed,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.bloodGroup,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    item.hospitalName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${item.distanceKm.toStringAsFixed(1)} km',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Aciliyet: ${item.urgencyLevel} • Onayladığınızda iletişim bilginiz yalnızca ilgili hastane ile paylaşılır.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (isPending)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border),
                      ),
                      onPressed: () {
                        ref
                            .read(notificationsProvider.notifier)
                            .respondToCall(
                              item.id,
                              NotificationCallStatus.declined,
                            );
                      },
                      child: const Text('Reddet'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: AppColors.primaryRed,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        ref
                            .read(notificationsProvider.notifier)
                            .respondToCall(
                              item.id,
                              NotificationCallStatus.accepted,
                            );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${item.hospitalName} çağrısı kabul edildi. Teşekkürler!',
                            ),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      },
                      child: const Text('Kabul Et'),
                    ),
                  ),
                ],
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: (isAccepted ? AppColors.success : AppColors.textSecondary)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isAccepted
                      ? 'Çağrı kabul edildi — Hastane bilgilendirildi.'
                      : 'Çağrı reddedildi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isAccepted
                        ? AppColors.success
                        : AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
