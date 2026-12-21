import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../providers/crisis_mode_provider.dart';

/// Ulusal Afet / Kriz Modu aktif olduğunda tüm kullanıcı ekranlarının en üstünde
/// yüksek kontrastlı kırmızı acil durum şeridi olarak görüntülenir.
class CrisisModeBanner extends ConsumerWidget {
  const CrisisModeBanner({
    super.key,
    this.onActionPressed,
    this.actionLabel = 'Acil Noktaları Gör',
  });

  final VoidCallback? onActionPressed;
  final String actionLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final crisis = ref.watch(crisisModeProvider);
    if (!crisis.isActive) return const SizedBox.shrink();

    final compact = MediaQuery.sizeOf(context).width < 600;

    return Semantics(
      liveRegion: true,
      label: 'Ulusal Afet ve Kriz Modu Aktif: ${crisis.affectedRegion}',
      child: Material(
        key: const Key('global_crisis_mode_banner'),
        color: const Color(0xFFB70D24),
        elevation: 3,
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFC8102E), Color(0xFF7D071A)],
            ),
            border: Border(
              bottom: BorderSide(color: Color(0xFFFFB4BE), width: 1.5),
            ),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 12 : 20,
            vertical: 10,
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0x33FFFFFF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'ULUSAL AFET / KRİZ MODU AKTİF',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 12.5,
                                letterSpacing: 0.4,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                crisis.affectedRegion,
                                style: const TextStyle(
                                  color: AppTheme.primaryRedDark,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            if (crisis.priorityBloodGroups.isNotEmpty)
                              Text(
                                'Öncelikli: ${crisis.priorityBloodGroups.join(", ")}',
                                style: const TextStyle(
                                  color: Color(0xFFFFE4E8),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          crisis.announcement,
                          maxLines: compact ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFFFF1F3),
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (onActionPressed != null)
                SizedBox(
                  height: 36,
                  child: FilledButton.icon(
                    key: const Key('crisis_banner_action_btn'),
                    onPressed: onActionPressed,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.primaryRedDark,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    icon: const Icon(Icons.directions_bus_outlined, size: 16),
                    label: Text(actionLabel),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
