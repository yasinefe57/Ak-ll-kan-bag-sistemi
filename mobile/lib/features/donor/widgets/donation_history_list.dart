import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../models/donor_models.dart';

/// Bağış geçmişi listesi. Kayıt yoksa motive edici `EmptyStateCard` gösterir.
class DonationHistoryList extends StatelessWidget {
  const DonationHistoryList({
    super.key,
    required this.history,
    this.onExploreMap,
    this.onSelectDonation,
  });

  final List<DonationHistoryItem> history;
  final VoidCallback? onExploreMap;
  final ValueChanged<DonationHistoryItem>? onSelectDonation;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return EmptyStateCard(
        icon: Icons.volunteer_activism_outlined,
        title: 'İlk Bağışınla Hayat Kurtarmaya Başla',
        description:
            'Henüz kayıtlı bir kan bağışın bulunmuyor. Yakın kan merkezlerini inceleyerek ilk rozetini kazanabilirsin.',
        actionLabel: onExploreMap != null ? 'Yakın Merkezleri Gör' : null,
        onAction: onExploreMap,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Bağış Geçmişi',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '${history.length} kayıt',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ...history.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onSelectDonation != null
                    ? () => onSelectDonation!(item)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: (item.isEmergencyResponse
                                  ? AppTheme.primaryRed
                                  : AppTheme.darkNavy)
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          item.isEmergencyResponse
                              ? Icons.bolt
                              : Icons.bloodtype_outlined,
                          color: item.isEmergencyResponse
                              ? AppTheme.primaryRed
                              : AppTheme.darkNavy,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.hospitalName,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.approximateArea} • ${_formatDate(item.donatedAt)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (onSelectDonation != null) ...[
                              const SizedBox(height: 4),
                              const Text(
                                'Kanım Nerede? & QR Sertifika →',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primaryRed,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${item.units} Ünite',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.darkNavy,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.isVerified ? 'Doğrulandı' : 'Onay Bekliyor',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: item.isVerified
                                  ? AppTheme.successGreen
                                  : AppTheme.warningAmber,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
