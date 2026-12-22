import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/mini_checkup_models.dart';

/// Sağlık Dosyası ekranında bağış sırasında ölçülen vital ve tarama sonuçlarını
/// görsel olarak özetleyen "Kişisel Sağlık Özeti (Mini Check-Up)" kartı.
class MiniCheckupCard extends StatelessWidget {
  const MiniCheckupCard({
    super.key,
    required this.summary,
  });

  final MiniCheckupSummary summary;

  Color _statusColor(CheckupMetricStatus status) {
    switch (status) {
      case CheckupMetricStatus.normal:
        return AppTheme.successGreen;
      case CheckupMetricStatus.borderline:
        return AppTheme.warningAmber;
      case CheckupMetricStatus.attention:
        return AppTheme.primaryRedDark;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('mini_checkup_summary_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryRed.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.monitor_heart_outlined,
                    color: AppTheme.primaryRed,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kişisel Sağlık Özeti (Mini Check-Up)',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Son bağışta ölçülen vital ve tarama bulgularınızın özeti',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (summary.serologyCleared
                            ? AppTheme.successGreen
                            : AppTheme.warningAmber)
                        .withOpacity(0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    summary.serologyCleared
                        ? 'Tarama Negatif / Temiz'
                        : 'Tarama İncelemede',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: summary.serologyCleared
                          ? AppTheme.successGreen
                          : AppTheme.warningAmber,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              summary.overallHeadline,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.darkNavy,
              ),
            ),
            const SizedBox(height: 12),
            for (final metric in summary.metrics) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          metric.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _statusColor(metric.status).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${metric.valueText} • ${metric.status.label}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: _statusColor(metric.status),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${metric.referenceRange} — ${metric.summaryNote}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
