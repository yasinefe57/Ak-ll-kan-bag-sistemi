import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/platelet_vigil_models.dart';

class PlateletVigilException implements Exception {
  const PlateletVigilException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Onkoloji & Lösemi hastaları için "Umut Nöbeti" Sürekli Trombosit Takvimi motoru.
class PlateletVigilNotifier extends StateNotifier<PlateletVigilState> {
  PlateletVigilNotifier(this._ref)
      : super(
          PlateletVigilState(
            schedules: [
              PlateletVigilSchedule(
                id: 'pv-1',
                anonymousPatientCode: 'ONK-2026-104',
                hospitalName: 'Hacettepe Onkoloji Hastanesi',
                department: 'Pediatrik Hematoloji & Lösemi',
                bloodGroup: 'A+',
                monthLabel: 'Ocak 2026',
                slots: [
                  PlateletVigilSlot(
                    id: 'pv-1-d5',
                    dayOfMonth: 5,
                    dateLabel: '5 Ocak',
                    donationDate: DateTime(2026, 1, 5, 10, 0),
                    assignedDonorMasked: PrivacyMasker.maskName('Kerem Yılmaz'),
                    reminderScheduledFor: DateTime(2026, 1, 3, 10, 0),
                  ),
                  PlateletVigilSlot(
                    id: 'pv-1-d10',
                    dayOfMonth: 10,
                    dateLabel: '10 Ocak',
                    donationDate: DateTime(2026, 1, 10, 10, 0),
                  ),
                  PlateletVigilSlot(
                    id: 'pv-1-d15',
                    dayOfMonth: 15,
                    dateLabel: '15 Ocak',
                    donationDate: DateTime(2026, 1, 15, 10, 0),
                  ),
                  PlateletVigilSlot(
                    id: 'pv-1-d20',
                    dayOfMonth: 20,
                    dateLabel: '20 Ocak',
                    donationDate: DateTime(2026, 1, 20, 10, 0),
                    assignedDonorMasked: PrivacyMasker.maskName('Selin Aydın'),
                    reminderScheduledFor: DateTime(2026, 1, 18, 10, 0),
                  ),
                  PlateletVigilSlot(
                    id: 'pv-1-d25',
                    dayOfMonth: 25,
                    dateLabel: '25 Ocak',
                    donationDate: DateTime(2026, 1, 25, 10, 0),
                  ),
                ],
              ),
              PlateletVigilSchedule(
                id: 'pv-2',
                anonymousPatientCode: 'ONK-2026-209',
                hospitalName: 'Ankara Bilkent Şehir Hastanesi',
                department: 'Erişkin Hematoloji',
                bloodGroup: '0-',
                monthLabel: 'Ocak 2026',
                slots: [
                  PlateletVigilSlot(
                    id: 'pv-2-d8',
                    dayOfMonth: 8,
                    dateLabel: '8 Ocak',
                    donationDate: DateTime(2026, 1, 8, 11, 0),
                  ),
                  PlateletVigilSlot(
                    id: 'pv-2-d14',
                    dayOfMonth: 14,
                    dateLabel: '14 Ocak',
                    donationDate: DateTime(2026, 1, 14, 11, 0),
                  ),
                  PlateletVigilSlot(
                    id: 'pv-2-d22',
                    dayOfMonth: 22,
                    dateLabel: '22 Ocak',
                    donationDate: DateTime(2026, 1, 22, 11, 0),
                  ),
                ],
              ),
            ],
            scheduledReminders: const [],
          ),
        );

  final Ref _ref;

  /// Hastane onayı ile yeni bir kronik/onkoloji hastası için aylık nöbet takvimi açar.
  PlateletVigilSchedule createSchedule({
    required String hospitalName,
    required String department,
    required String bloodGroup,
    required String monthLabel,
    required List<int> daysOfMonth,
  }) {
    final code = 'ONK-2026-${300 + state.schedules.length * 17}';
    final slots = daysOfMonth
        .map(
          (day) => PlateletVigilSlot(
            id: 'pv-${DateTime.now().millisecondsSinceEpoch}-$day',
            dayOfMonth: day,
            dateLabel: '$day Ocak',
            donationDate: DateTime(2026, 1, day, 10, 0),
          ),
        )
        .toList();

    final schedule = PlateletVigilSchedule(
      id: 'pv-${DateTime.now().millisecondsSinceEpoch}',
      anonymousPatientCode: code,
      hospitalName: hospitalName,
      department: department,
      bloodGroup: bloodGroup,
      monthLabel: monthLabel,
      slots: slots,
    );

    state = state.copyWith(schedules: [schedule, ...state.schedules]);
    _ref.read(auditLogProvider.notifier).record(
      action: AuditAction.plateletVigilScheduleCreated,
      actorName: hospitalName,
      actorRole: 'hospital',
      targetId: code,
      detail:
          'Umut Nöbeti aylık trombosit takvimi açıldı ($bloodGroup, ${slots.length} gün)',
    );
    return schedule;
  }

  /// Gönüllü donörün takvimden uygun olduğu bir günü seçerek bağış zincirine katılmasını sağlar
  /// ve 2 gün öncesine otomatik hatırlatma bildirimi (simülasyon) planlar.
  VigilReminderNotification claimVigilDay({
    required String scheduleId,
    required String slotId,
    required String donorName,
  }) {
    final sIdx = state.schedules.indexWhere((s) => s.id == scheduleId);
    if (sIdx == -1) {
      throw const PlateletVigilException('Nöbet takvimi bulunamadı.');
    }
    final schedule = state.schedules[sIdx];
    final slotIdx = schedule.slots.indexWhere((sl) => sl.id == slotId);
    if (slotIdx == -1) {
      throw const PlateletVigilException('Seçilen nöbet günü bulunamadı.');
    }
    final slot = schedule.slots[slotIdx];
    if (!slot.isAvailable) {
      throw const PlateletVigilException(
        'Bu gün için başka bir gönüllü donör nöbeti üstlenmiştir.',
      );
    }

    final reminderTime = slot.donationDate.subtract(const Duration(days: 2));
    final updatedSlot = slot.copyWith(
      assignedDonorMasked: PrivacyMasker.maskName(donorName),
      reminderScheduledFor: reminderTime,
    );
    final updatedSlots = [...schedule.slots];
    updatedSlots[slotIdx] = updatedSlot;

    final updatedSchedules = [...state.schedules];
    updatedSchedules[sIdx] = schedule.copyWith(slots: updatedSlots);

    final reminder = VigilReminderNotification(
      id: 'rem-${DateTime.now().millisecondsSinceEpoch}',
      patientCode: schedule.anonymousPatientCode,
      hospitalName: schedule.hospitalName,
      donationDateLabel: slot.dateLabel,
      scheduledAt: reminderTime,
      message:
          'Umut Nöbeti Hatırlatması: ${slot.dateLabel} tarihli ${schedule.hospitalName} (${schedule.anonymousPatientCode}) trombosit bağışınıza 2 gün kaldı.',
    );

    state = state.copyWith(
      schedules: updatedSchedules,
      scheduledReminders: [reminder, ...state.scheduledReminders],
    );

    _ref.read(auditLogProvider.notifier).record(
      action: AuditAction.plateletVigilDayClaimed,
      actorName: donorName,
      actorRole: 'donor',
      targetId: '${schedule.anonymousPatientCode}-${slot.dateLabel}',
      detail:
          'Donör (${updatedSlot.assignedDonorMasked}) nöbet gününü seçti; 2 gün önce (${reminderTime.day}.${reminderTime.month}.${reminderTime.year}) hatırlatma planlandı.',
    );

    return reminder;
  }
}

final plateletVigilProvider =
    StateNotifierProvider<PlateletVigilNotifier, PlateletVigilState>(
  (ref) => PlateletVigilNotifier(ref),
);
