import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/privacy_masker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/skeleton_widgets.dart';
import '../models/blood_request_model.dart';
import '../providers/emergency_request_provider.dart';
import '../widgets/live_share_card_sheet.dart';

/// Sayfalı (paginated) ve yerel önbellekli (cached) aktif acil kan talepleri ekranı.
/// Yalnızca "Doğrulanmış Kurumsal Talep" rozetine sahip ve 3 rapora ulaşmamış
/// talepleri listeler; "Şüpheli Talep Bildir" aksiyonunu sunar.
class ActiveRequestsPage extends ConsumerStatefulWidget {
  const ActiveRequestsPage({
    super.key,
    required this.onCreateNewRequest,
  });

  final VoidCallback onCreateNewRequest;

  @override
  ConsumerState<ActiveRequestsPage> createState() => _ActiveRequestsPageState();
}

class _ActiveRequestsPageState extends ConsumerState<ActiveRequestsPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(activeRequestsProvider.notifier).loadInitial();
    });
  }

  void _reportSuspicious(BloodRequestItem item) {
    try {
      final updated = ref
          .read(requestModerationProvider.notifier)
          .reportSuspiciousRequest(requestId: item.id);
      if (!mounted) return;
      final isHidden = updated.verificationStatus ==
          RequestVerificationStatus.hiddenSuspicious;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor:
              isHidden ? AppTheme.primaryRedDark : AppTheme.warningAmber,
          content: Text(
            isHidden
                ? 'Talep 3 şüpheli bildirime ulaştığı için otomatik gizlendi ve Audit Log\'a kaydedildi.'
                : 'Şüpheli talep bildirildi (${updated.reportCount}/3). Denetim günlüğüne kaydedildi.',
          ),
        ),
      );
    } on RequestPolicyException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.darkNavy,
          content: Text(e.message),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(
      activeRequestsProvider.select((s) => s.isLoading),
    );
    final items = ref.watch(
      activeRequestsProvider.select((s) => s.items),
    );
    final selectedGroup = ref.watch(
      activeRequestsProvider.select((s) => s.bloodGroupFilter),
    );
    final hasMore = ref.watch(
      activeRequestsProvider.select((s) => s.hasMore),
    );
    final isLoadingMore = ref.watch(
      activeRequestsProvider.select((s) => s.isLoadingMore),
    );

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 4,
          ),
          child: Row(
            children: [
              _GroupFilterChip(
                label: 'Tümü',
                selected: selectedGroup == null,
                onTap: () => ref
                    .read(activeRequestsProvider.notifier)
                    .setBloodGroupFilter(null),
              ),
              ...kBloodGroups.map(
                (group) => _GroupFilterChip(
                  label: group,
                  selected: selectedGroup == group,
                  onTap: () => ref
                      .read(activeRequestsProvider.notifier)
                      .setBloodGroupFilter(group),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: isLoading && items.isEmpty
              ? const RequestListSkeleton()
              : items.isEmpty
                  ? EmptyStateCard(
                      icon: Icons.bloodtype_outlined,
                      title: 'Aktif Doğrulanmış Talep Bulunamadı',
                      description: selectedGroup == null
                          ? 'Şu anda yayında doğrulanmış acil kan talebi bulunmuyor. İhtiyaç halinde 3 adımda yeni çağrı başlatabilirsiniz.'
                          : '$selectedGroup kan grubu için aktif çağrı bulunmuyor. Filtreyi temizleyebilir veya yeni talep oluşturabilirsiniz.',
                      actionLabel: selectedGroup == null
                          ? 'Acil Talep Oluştur'
                          : 'Filtreyi Temizle',
                      onAction: selectedGroup == null
                          ? widget.onCreateNewRequest
                          : () => ref
                              .read(activeRequestsProvider.notifier)
                              .setBloodGroupFilter(null),
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref
                          .read(activeRequestsProvider.notifier)
                          .loadInitial(forceRefresh: true),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          96,
                        ),
                        itemCount: items.length + (hasMore ? 1 : 0),
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm + 4),
                        itemBuilder: (context, index) {
                          if (index == items.length) {
                            return OutlinedButton(
                              onPressed: isLoadingMore
                                  ? null
                                  : () => ref
                                      .read(activeRequestsProvider.notifier)
                                      .loadMore(),
                              child: isLoadingMore
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Daha Fazla Talep Yükle'),
                            );
                          }

                          return _BloodRequestCard(
                            item: items[index],
                            onReportSuspicious: () =>
                                _reportSuspicious(items[index]),
                            onOpenLiveShare: () => showLiveShareCardSheet(
                              context,
                              ref,
                              item: items[index],
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

class _GroupFilterChip extends StatelessWidget {
  const _GroupFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) => onTap(),
          selectedColor: AppTheme.primaryRed,
          labelStyle: TextStyle(
            color: selected ? Colors.white : AppTheme.darkNavy,
            fontWeight: FontWeight.w700,
          ),
          backgroundColor: AppTheme.surfaceWhite,
          side: BorderSide(
            color: selected ? AppTheme.primaryRed : AppTheme.borderLight,
          ),
        ),
      ),
    );
  }
}

class _BloodRequestCard extends StatelessWidget {
  const _BloodRequestCard({
    required this.item,
    required this.onReportSuspicious,
    required this.onOpenLiveShare,
  });

  final BloodRequestItem item;
  final VoidCallback onReportSuspicious;
  final VoidCallback onOpenLiveShare;

  @override
  Widget build(BuildContext context) {
    final urgencyColor = switch (item.urgency) {
      RequestUrgency.critical => AppTheme.primaryRed,
      RequestUrgency.urgent => AppTheme.warningAmber,
      RequestUrgency.normal => AppTheme.darkNavy,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      item.bloodGroup,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            key: Key('verified_institutional_badge_${item.id}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.successGreen.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified_rounded,
                                  size: 13,
                                  color: AppTheme.successGreen,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Doğrulanmış Kurumsal Talep',
                                  style: TextStyle(
                                    color: AppTheme.successGreen,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: urgencyColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.urgency.label,
                              style: TextStyle(
                                color: urgencyColor,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${item.unitsNeeded} Ünite',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs + 2),
                      Text(
                        item.hospitalName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.department} • ${item.approximateArea}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (item.protocolNo.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Protokol: ${PrivacyMasker.maskProtocolNo(item.protocolNo)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                if (item.reportCount > 0)
                  Text(
                    'Bildirim: ${item.reportCount}/3',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.warningAmber,
                    ),
                  ),
                OutlinedButton.icon(
                  key: Key('live_share_btn_${item.id}'),
                  onPressed: onOpenLiveShare,
                  icon: const Icon(
                    Icons.share_rounded,
                    size: 16,
                    color: AppTheme.primaryRed,
                  ),
                  label: const Text(
                    'Canlı Paylaş',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                ),
                TextButton.icon(
                  key: Key('report_suspicious_btn_${item.id}'),
                  onPressed: onReportSuspicious,
                  icon: const Icon(
                    Icons.flag_outlined,
                    size: 16,
                    color: AppTheme.primaryRedDark,
                  ),
                  label: const Text(
                    'Şüpheli Talep Bildir',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryRedDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
