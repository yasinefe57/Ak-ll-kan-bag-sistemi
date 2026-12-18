import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../models/map_marker_item.dart';

/// Haritada bir işaretçiye dokunulduğunda açılan erişilebilir detay alt sayfası.
class MarkerDetailSheet extends StatelessWidget {
  const MarkerDetailSheet({
    super.key,
    required this.marker,
    required this.onCreateRequestHere,
  });

  final MapMarkerItem marker;
  final VoidCallback onCreateRequestHere;

  @override
  Widget build(BuildContext context) {
    final isEmergency = marker.category == MapMarkerCategory.emergencyRequest;
    final badgeColor = isEmergency
        ? AppTheme.primaryRed
        : marker.category == MapMarkerCategory.bloodCenter
            ? const Color(0xFF0369A1)
            : AppTheme.darkNavy;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    marker.categoryLabel,
                    style: TextStyle(
                      color: badgeColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                if (marker.distanceKm != null)
                  Text(
                    '~${marker.distanceKm!.toStringAsFixed(1)} km',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              marker.title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 19,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: AppTheme.slateMuted,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    marker.approximateArea,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            if (marker.bloodGroup != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm + 4),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.bloodtype, color: AppTheme.primaryRed),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Aranan Grup: ${marker.bloodGroup}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    const Spacer(),
                    if (marker.unitsNeeded != null)
                      Text(
                        '${marker.unitsNeeded} Ünite',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryRed,
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'KVKK Notu: Güvenliğiniz için haritada yalnızca hastane/kan merkezi ve yaklaşık bölge gösterilir.',
              style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onCreateRequestHere,
                icon: const Icon(Icons.emergency_share_outlined),
                label: Text(
                  isEmergency
                      ? 'Bu Bölgede Yeni Talep Oluştur'
                      : 'Bu Hastane İçin Acil Talep Başlat',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
