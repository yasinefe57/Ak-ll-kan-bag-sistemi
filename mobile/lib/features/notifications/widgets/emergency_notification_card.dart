import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../request/models/blood_request_model.dart';
import '../models/notification_models.dart';

/// Tek dokunuşla kabul/ret destekli acil çağrı bildirim kartı.
/// Tüm aksiyon butonları WCAG `48x48 dp` dokunma alanını sağlar.
class EmergencyNotificationCard extends StatelessWidget {
  const EmergencyNotificationCard({
    super.key,
    required this.item,
    required this.isProcessing,
    required this.onAccept,
    required this.onDecline,
  });

  final EmergencyCallNotification item;
  final bool isProcessing;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final urgencyColor = switch (item.urgency) {
      RequestUrgency.critical => AppTheme.primaryRed,
      RequestUrgency.urgent => AppTheme.warningAmber,
      RequestUrgency.normal => AppTheme.darkNavy,
    };

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: item.isPending
              ? urgencyColor.withOpacity(0.5)
              : AppTheme.borderLight,
          width: item.isPending ? 1.5 : 1,
        ),
      ),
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
                      Row(
                        children: [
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
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '~${item.distanceKm.toStringAsFixed(1)} km • ${item.unitsNeeded} Ünite',
                            style: Theme.of(context).textTheme.bodySmall,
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
                        item.approximateArea,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            Row(
              children: [
                Icon(
                  item.contactShared
                      ? Icons.verified_user_outlined
                      : Icons.lock_outline,
                  size: 16,
                  color: item.contactShared
                      ? AppTheme.successGreen
                      : AppTheme.slateMuted,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: Text(
                    item.contactShared
                        ? 'Onayınız ile iletişim bilginiz ilgili merkezle paylaşıldı.'
                        : 'KVKK: İletişim bilgileriniz yalnızca kabul ederseniz paylaşılır.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.slateMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (item.isPending)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isProcessing ? null : onDecline,
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Reddet'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 4),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: isProcessing ? null : onAccept,
                      icon: isProcessing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check, size: 18),
                      label: const Text('Kabul Et'),
                    ),
                  ),
                ],
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm + 2,
                ),
                decoration: BoxDecoration(
                  color: (item.responseStatus ==
                              NotificationResponseStatus.accepted
                          ? AppTheme.successGreen
                          : AppTheme.slateMuted)
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Durum: ${item.responseStatus.label}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: item.responseStatus ==
                            NotificationResponseStatus.accepted
                        ? AppTheme.successGreen
                        : AppTheme.slateMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
