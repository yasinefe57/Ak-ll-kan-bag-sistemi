import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/searchable_province_field.dart';
import '../models/center_queue_models.dart';
import '../services/center_queue_service.dart';

/// Kan Merkezleri için Canlı Yoğunluk Durumu ve Online Sıra Sistemi paneli.
class CenterQueuePanel extends ConsumerWidget {
  const CenterQueuePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final centers = ref.watch(
      centerQueueProvider.select((s) => s.centers),
    );
    final selectedProvince = ref.watch(
      centerQueueProvider.select((s) => s.selectedProvince),
    );
    final activeTicket = ref.watch(
      centerQueueProvider.select((s) => s.activeTicket),
    );
    final lastNotification = ref.watch(
      centerQueueProvider.select((s) => s.lastNotification),
    );

    return Card(
      key: const Key('center_queue_panel'),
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
                    color: const Color(0xFFFDECEE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.confirmation_number_outlined,
                    color: AppTheme.primaryRed,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Canlı Merkez Yoğunluğu ve Online Sıra',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Merkeze gitmeden anlık bekleme süresini görün ve online sıra alın.',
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
            SearchableProvinceField(
              key: const Key('center_queue_province_picker'),
              value: selectedProvince,
              labelText: 'İl Seçin (81 İl Kan Merkezleri)',
              isDense: true,
              onChanged: (province) => ref
                  .read(centerQueueProvider.notifier)
                  .selectProvince(province),
            ),
            if (lastNotification != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('center_queue_notification_banner'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF86EFAC)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      color: AppTheme.successGreen,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        lastNotification,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (activeTicket != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('center_queue_active_ticket_card'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5E0C1B), Color(0xFF2B040C)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            activeTicket.queueNumber,
                            style: const TextStyle(
                              color: AppTheme.primaryRed,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          activeTicket.isTurnNear
                              ? 'Sıranız Yaklaştı'
                              : 'Aktif Sıra',
                          style: TextStyle(
                            color: activeTicket.isTurnNear
                                ? const Color(0xFF86EFAC)
                                : const Color(0xFFFFD5DC),
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      activeTicket.centerName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      activeTicket.peopleAhead == 0
                          ? 'Sıra sizde! Bankoya geçebilirsiniz.'
                          : 'Önünüzde ${activeTicket.peopleAhead} kişi • Tahmini ~${activeTicket.estimatedMinutes} dk bekleme',
                      style: const TextStyle(
                        color: Color(0xFFFFD5DC),
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          key: const Key('center_queue_advance_btn'),
                          onPressed: () => ref
                              .read(centerQueueProvider.notifier)
                              .advanceQueueSimulation(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.primaryRed,
                          ),
                          icon: const Icon(Icons.fast_forward_rounded, size: 18),
                          label: const Text('Sıra İlerlemesini Simüle Et'),
                        ),
                        OutlinedButton.icon(
                          key: const Key('center_queue_cancel_btn'),
                          onPressed: () => ref
                              .read(centerQueueProvider.notifier)
                              .cancelTicket(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0x88FFFFFF)),
                          ),
                          icon: const Icon(Icons.close, size: 18),
                          label: const Text('Sırayı İptal Et'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            for (final center in centers)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                center.centerName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${center.district} • ${center.distanceKm.toStringAsFixed(1)} km',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.slateMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: center.crowdLevel.bgColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Yoğunluk: ${center.crowdLevel.label}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: center.crowdLevel.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_outlined,
                          size: 16,
                          color: AppTheme.slateMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Şu an ~${center.estimatedWaitMinutes} dk bekleme var (${center.peopleAhead} kişi)',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.darkNavy,
                            ),
                          ),
                        ),
                        FilledButton(
                          key: Key('take_queue_${center.centerId}'),
                          onPressed: center.isOpen
                              ? () => ref
                                  .read(centerQueueProvider.notifier)
                                  .takeQueueTicket(center.centerId)
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primaryRed,
                            minimumSize: const Size(48, 40),
                          ),
                          child: const Text('Online Sıra Al'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
