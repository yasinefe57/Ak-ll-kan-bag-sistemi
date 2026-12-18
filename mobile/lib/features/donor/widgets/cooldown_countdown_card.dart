import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/donor_models.dart';

/// 90/120 günlük tıbbi bekleme süresi geri sayım göstergesi.
/// Yüksek kontrast (>= 4.5:1) ve sade Türkçe durum bilgisi sunar.
class CooldownCountdownCard extends StatelessWidget {
  const CooldownCountdownCard({
    super.key,
    required this.profile,
  });

  final DonorProfileSummary profile;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final remainingDays = profile.remainingCooldownDays();
    final isEligible = remainingDays == 0;
    final progress = profile.cooldownProgress();
    final statusColor =
        isEligible ? AppTheme.successGreen : AppTheme.primaryRed;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                      profile.bloodGroup,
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
                      Text(
                        profile.donorName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${profile.totalDonations} Toplam Bağış • ${profile.requiredCooldownDays} Gün Kuralı',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isEligible ? 'Uygun' : 'Beklemede',
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                SizedBox(
                  width: 72,
                  height: 72,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 7,
                        backgroundColor: AppTheme.borderLight,
                        valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                      ),
                      Center(
                        child: isEligible
                            ? Icon(
                                Icons.check_circle,
                                color: statusColor,
                                size: 30,
                              )
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$remainingDays',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: statusColor,
                                    ),
                                  ),
                                  const Text(
                                    'gün',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.slateMuted,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEligible
                            ? 'Yeni Kan Bağışına Uygunsunuz'
                            : 'Sonraki Bağışa $remainingDays Gün Kaldı',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        isEligible
                            ? 'Tıbbi bekleme süreniz tamamlandı. Yakın acil çağrılara yanıt verebilirsiniz.'
                            : 'Sağlığınız için ${profile.requiredCooldownDays} günlük bekleme süresi uygulanır. '
                                '${profile.nextEligibleDate != null ? 'Uygun tarih: ${_formatDate(profile.nextEligibleDate!)}.' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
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
