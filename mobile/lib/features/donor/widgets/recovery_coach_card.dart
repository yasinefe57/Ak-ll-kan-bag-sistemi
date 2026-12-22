import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/recovery_coach_models.dart';

/// Bağış tamamlandığında aktif olan 72 Saatlik Toparlanma Koçu kartı.
class RecoveryCoachCard extends ConsumerWidget {
  const RecoveryCoachCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coach = ref.watch(recoveryCoachProvider);
    if (!coach.isActive) return const SizedBox.shrink();

    final percent = (coach.overallProgress * 100).round();

    return Card(
      key: const Key('recovery_coach_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.healing_outlined,
                    color: AppTheme.successGreen,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '72 Saatlik Toparlanma Koçu',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Bağış sonrası sıvı alımı, demir destekli beslenme ve dinlenme takibi',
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
                    color: AppTheme.primaryRed.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '%$percent',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Sıvı Alımı (Su Takibi)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.backgroundLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.water_drop_outlined,
                            color: Color(0xFF0284C7),
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Günlük Sıvı Alımı (Su Takibi)',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${coach.waterIntakeMl} / ${coach.waterTargetMl} ml',
                        key: const Key('recovery_water_text'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: coach.waterProgress,
                      minHeight: 8,
                      backgroundColor: Colors.white,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF0284C7),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      key: const Key('recovery_add_water_btn'),
                      onPressed: () {
                        ref
                            .read(recoveryCoachProvider.notifier)
                            .addWaterGlass(ml: 250);
                      },
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('+1 Bardak Su (250 ml)'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Demir destekli beslenme ve dinlenme adımları
            for (final item in coach.items)
              CheckboxListTile(
                key: Key('recovery_item_${item.id}'),
                value: item.completed,
                dense: true,
                contentPadding: EdgeInsets.zero,
                activeColor: AppTheme.successGreen,
                onChanged: (_) {
                  ref.read(recoveryCoachProvider.notifier).toggleItem(item.id);
                },
                title: Text(
                  '${item.category}: ${item.title}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    decoration:
                        item.completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Text(
                  item.description,
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
