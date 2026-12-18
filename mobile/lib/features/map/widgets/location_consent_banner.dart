import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../services/location_service.dart';

/// KVKK gereği konum izni almadan önce açık rıza isteyen bilgilendirme kartı.
class LocationConsentBanner extends StatelessWidget {
  const LocationConsentBanner({
    super.key,
    required this.permissionState,
    required this.onAllowLocation,
    required this.onOpenSettings,
  });

  final LocationPermissionState permissionState;
  final VoidCallback onAllowLocation;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    if (permissionState == LocationPermissionState.granted) {
      return const SizedBox.shrink();
    }

    final needsSettings =
        permissionState == LocationPermissionState.deniedForever ||
            permissionState == LocationPermissionState.serviceDisabled;

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppTheme.darkNavy,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.privacy_tip_outlined,
            color: Colors.white,
            size: 24,
          ),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Konum İzni ve KVKK Güvencesi',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  needsSettings
                      ? 'Yakın hastaneleri görmek için cihaz ayarlarından konum iznini açabilirsiniz.'
                      : 'Konumunuz yalnızca yakın hastane ve kan merkezlerini listelemek için kullanılır; açık adresiniz paylaşılmaz.',
                  style: const TextStyle(
                    color: Color(0xFFE2E8F0),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: ElevatedButton(
              onPressed: needsSettings ? onOpenSettings : onAllowLocation,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryRed,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(needsSettings ? 'Ayarlar' : 'İzin Ver'),
            ),
          ),
        ],
      ),
    );
  }
}
