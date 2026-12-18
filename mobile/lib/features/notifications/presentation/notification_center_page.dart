import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/skeleton_widgets.dart';
import '../providers/notification_provider.dart';
import '../widgets/emergency_notification_card.dart';

/// Bildirim Merkezi: Gelen acil kan çağrılarını tek dokunuşla kabul/ret etme.
class NotificationCenterPage extends ConsumerStatefulWidget {
  const NotificationCenterPage({super.key});

  @override
  ConsumerState<NotificationCenterPage> createState() =>
      _NotificationCenterPageState();
}

class _NotificationCenterPageState
    extends ConsumerState<NotificationCenterPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(notificationCenterProvider.notifier).initialize();
    });
  }

  Future<void> _handleRespond(String id, bool accept) async {
    final message = await ref
        .read(notificationCenterProvider.notifier)
        .respondToNotification(notificationId: id, accept: accept);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: accept ? AppTheme.successGreen : AppTheme.darkNavy,
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(
      notificationCenterProvider.select((s) => s.isLoading),
    );
    final showPendingOnly = ref.watch(
      notificationCenterProvider.select((s) => s.showPendingOnly),
    );
    final visibleItems = ref.watch(
      notificationCenterProvider.select((s) => s.visibleItems),
    );
    final pendingCount = ref.watch(
      notificationCenterProvider.select((s) => s.pendingCount),
    );
    final processingId = ref.watch(
      notificationCenterProvider.select((s) => s.processingId),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm + 4,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: ChoiceChip(
                  label: const Text('Tümü'),
                  selected: !showPendingOnly,
                  onSelected: (_) => ref
                      .read(notificationCenterProvider.notifier)
                      .setPendingFilter(false),
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: !showPendingOnly ? Colors.white : AppTheme.darkNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: ChoiceChip(
                  label: Text('Bekleyen ($pendingCount)'),
                  selected: showPendingOnly,
                  onSelected: (_) => ref
                      .read(notificationCenterProvider.notifier)
                      .setPendingFilter(true),
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: showPendingOnly ? Colors.white : AppTheme.darkNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: isLoading && visibleItems.isEmpty
              ? const RequestListSkeleton()
              : visibleItems.isEmpty
                  ? EmptyStateCard(
                      icon: Icons.notifications_none_outlined,
                      title: showPendingOnly
                          ? 'Bekleyen Acil Çağrı Yok'
                          : 'Henüz Bildiriminiz Bulunmuyor',
                      description: showPendingOnly
                          ? 'Tüm acil kan çağrılarını yanıtladınız. Yeni bir uyumlu çağrı geldiğinde anında bildirim alacaksınız.'
                          : 'Yakınınızda kan grubunuzla uyumlu bir acil çağrı açıldığında burada görüntülenecektir.',
                      actionLabel:
                          showPendingOnly ? 'Tüm Bildirimleri Gör' : 'Yenile',
                      onAction: () {
                        if (showPendingOnly) {
                          ref
                              .read(notificationCenterProvider.notifier)
                              .setPendingFilter(false);
                        } else {
                          ref
                              .read(notificationCenterProvider.notifier)
                              .loadNotifications(forceRefresh: true);
                        }
                      },
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(notificationCenterProvider.notifier)
                          .loadNotifications(forceRefresh: true),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          96,
                        ),
                        itemCount: visibleItems.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm + 4),
                        itemBuilder: (context, index) {
                          final item = visibleItems[index];
                          return EmergencyNotificationCard(
                            item: item,
                            isProcessing: processingId == item.id,
                            onAccept: () => _handleRespond(item.id, true),
                            onDecline: () => _handleRespond(item.id, false),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}
