import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../hospital/models/autologous_donation_models.dart';
import '../../hospital/services/autologous_donation_service.dart';

/// Standart bağışçı rolünde gizli tutulan, yalnızca yetkili kurum/hekim
/// görünümünde salt okunur özet sunabilen otolog takip kartı.
class DonorAutologousCard extends ConsumerWidget {
  const DonorAutologousCard({
    super.key,
    this.actorRole = 'donor',
  });

  final String actorRole;

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionRole = ref.watch(authProvider.select((s) => s.user?.role));
    final hasSessionAccess =
        sessionRole == AuthRole.hospital || sessionRole == AuthRole.admin;
    if (!hasSessionAccess && !isAuthorizedAutologousRole(actorRole)) {
      return const SizedBox.shrink();
    }

    final records = ref.watch(
      autologousDonationProvider.select((s) => s.records),
    );

    if (records.isEmpty) return const SizedBox.shrink();
    final rec = records.first;

    return Card(
      key: const Key('donor_autologous_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.lock_person_outlined,
                    color: AppTheme.primaryRed,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Otolog (Kendi Kendine) Kan Bağışı Takibi',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'Planlı ameliyatınız için yalnızca adınıza ayrılan ünite',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _pill('Ünite Barkodu', rec.unitBarcode),
                _pill('Ameliyat Tarihi', _formatDate(rec.plannedSurgeryDate)),
                _pill(
                  'Saklama Geri Sayımı',
                  '${rec.remainingStorageDays()} gün kaldı',
                ),
                _pill(
                  'Rezervasyon Kilidi',
                  rec.isReservationLocked
                      ? 'Kilitli (Size Özel)'
                      : 'Kilit Yok',
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Merkez: ${rec.hospitalName} • Durum: ${rec.status.label}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.slateMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.slateMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkNavy,
            ),
          ),
        ],
      ),
    );
  }
}
