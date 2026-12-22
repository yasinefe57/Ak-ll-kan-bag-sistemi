import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/platelet_vigil_models.dart';
import '../services/platelet_vigil_service.dart';

/// Onkoloji & Lösemi Hastaları İçin "Umut Nöbeti" Sürekli Trombosit Takvimi.
class PlateletVigilCalendarPanel extends ConsumerWidget {
  const PlateletVigilCalendarPanel({
    super.key,
    this.actorRole = 'donor',
    this.hospitalName = 'Hacettepe Onkoloji Hastanesi',
  });

  final String actorRole;
  final String hospitalName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedules = ref.watch(
      plateletVigilProvider.select((s) => s.schedules),
    );
    final reminders = ref.watch(
      plateletVigilProvider.select((s) => s.scheduledReminders),
    );
    final user = ref.watch(authProvider.select((s) => s.user));

    return Card(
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
                    color: AppTheme.primaryRed.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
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
                        'Umut Nöbeti — Sürekli Trombosit Takvimi',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Onkoloji ve lösemi hastaları için aylık aferez bağış zinciri. Seçilen gün için 2 gün önceden otomatik hatırlatma planlanır.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (actorRole == 'hospital') ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  key: const Key('create_platelet_vigil_schedule_btn'),
                  onPressed: () {
                    final created = ref
                        .read(plateletVigilProvider.notifier)
                        .createSchedule(
                          hospitalName: hospitalName,
                          department: 'Onkoloji & Hematoloji',
                          bloodGroup: 'A+',
                          monthLabel: 'Ocak 2026',
                          daysOfMonth: const [7, 12, 18, 24],
                        );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: AppTheme.successGreen,
                        content: Text(
                          '${created.anonymousPatientCode} için Umut Nöbeti takvimi açıldı.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: const Text('Yeni Onkoloji Takvimi Aç'),
                ),
              ),
            ],
            const SizedBox(height: 12),
            for (final PlateletVigilSchedule schedule in schedules) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryRed,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            schedule.bloodGroup,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${schedule.anonymousPatientCode} • ${schedule.hospitalName}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${schedule.filledCount}/${schedule.slots.length} Gün',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.successGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${schedule.department} • ${schedule.monthLabel}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final slot in schedule.slots)
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: AppSpacing.minTouchTarget,
                            ),
                            child: ActionChip(
                              key: Key('vigil_slot_${slot.id}'),
                              avatar: Icon(
                                slot.isAvailable
                                    ? Icons.event_available_outlined
                                    : Icons.verified_rounded,
                                size: 16,
                                color: slot.isAvailable
                                    ? AppTheme.primaryRed
                                    : AppTheme.successGreen,
                              ),
                              backgroundColor: slot.isAvailable
                                  ? Colors.white
                                  : AppTheme.successGreen.withOpacity(0.12),
                              side: BorderSide(
                                color: slot.isAvailable
                                    ? AppTheme.primaryRed.withOpacity(0.4)
                                    : AppTheme.successGreen,
                              ),
                              label: Text(
                                slot.isAvailable
                                    ? "${slot.dateLabel}'ta Ben"
                                    : '${slot.dateLabel} (${slot.assignedDonorMasked})',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: slot.isAvailable
                                      ? AppTheme.darkNavy
                                      : AppTheme.successGreen,
                                ),
                              ),
                              onPressed: slot.isAvailable
                                  ? () {
                                      try {
                                        final reminder = ref
                                            .read(plateletVigilProvider.notifier)
                                            .claimVigilDay(
                                              scheduleId: schedule.id,
                                              slotId: slot.id,
                                              donorName: user?.fullName ??
                                                  'Gönüllü Donör',
                                            );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            backgroundColor:
                                                AppTheme.successGreen,
                                            content: Text(
                                              '${slot.dateLabel} nöbeti sizin adınıza ayrıldı! 2 gün önce otomatik hatırlatma planlandı: ${reminder.scheduledAt.day}.${reminder.scheduledAt.month}.${reminder.scheduledAt.year}',
                                            ),
                                          ),
                                        );
                                      } on PlateletVigilException catch (e) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            backgroundColor:
                                                AppTheme.primaryRedDark,
                                            content: Text(e.message),
                                          ),
                                        );
                                      }
                                    }
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (reminders.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                key: const Key('vigil_reminder_banner'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.successGreen.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.successGreen.withOpacity(0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.notifications_active_outlined,
                      color: AppTheme.successGreen,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        reminders.first.message,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkNavy,
                        ),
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
