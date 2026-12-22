import 'package:flutter/foundation.dart';

/// Aylık Trombosit (Aferez) Nöbet Takvimi tekil gün slotu.
@immutable
class PlateletVigilSlot {
  const PlateletVigilSlot({
    required this.id,
    required this.dayOfMonth,
    required this.dateLabel,
    required this.donationDate,
    this.assignedDonorMasked,
    this.reminderScheduledFor,
  });

  final String id;
  final int dayOfMonth;
  final String dateLabel;
  final DateTime donationDate;
  final String? assignedDonorMasked;
  final DateTime? reminderScheduledFor;

  bool get isAvailable => assignedDonorMasked == null;

  PlateletVigilSlot copyWith({
    String? assignedDonorMasked,
    DateTime? reminderScheduledFor,
  }) {
    return PlateletVigilSlot(
      id: id,
      dayOfMonth: dayOfMonth,
      dateLabel: dateLabel,
      donationDate: donationDate,
      assignedDonorMasked: assignedDonorMasked ?? this.assignedDonorMasked,
      reminderScheduledFor: reminderScheduledFor ?? this.reminderScheduledFor,
    );
  }
}

/// Hastane onaylı kronik/onkoloji hastası için Aylık Umut Nöbeti takvimi.
@immutable
class PlateletVigilSchedule {
  const PlateletVigilSchedule({
    required this.id,
    required this.anonymousPatientCode,
    required this.hospitalName,
    required this.department,
    required this.bloodGroup,
    required this.monthLabel,
    required this.slots,
  });

  final String id;
  final String anonymousPatientCode;
  final String hospitalName;
  final String department;
  final String bloodGroup;
  final String monthLabel;
  final List<PlateletVigilSlot> slots;

  int get filledCount => slots.where((s) => !s.isAvailable).length;

  PlateletVigilSchedule copyWith({List<PlateletVigilSlot>? slots}) {
    return PlateletVigilSchedule(
      id: id,
      anonymousPatientCode: anonymousPatientCode,
      hospitalName: hospitalName,
      department: department,
      bloodGroup: bloodGroup,
      monthLabel: monthLabel,
      slots: slots ?? this.slots,
    );
  }
}

/// Sırası gelen donör için 2 gün önceden planlanan hatırlatma bildirimi (simülasyon).
@immutable
class VigilReminderNotification {
  const VigilReminderNotification({
    required this.id,
    required this.patientCode,
    required this.hospitalName,
    required this.donationDateLabel,
    required this.scheduledAt,
    required this.message,
  });

  final String id;
  final String patientCode;
  final String hospitalName;
  final String donationDateLabel;
  final DateTime scheduledAt;
  final String message;
}

@immutable
class PlateletVigilState {
  const PlateletVigilState({
    required this.schedules,
    required this.scheduledReminders,
  });

  final List<PlateletVigilSchedule> schedules;
  final List<VigilReminderNotification> scheduledReminders;

  PlateletVigilState copyWith({
    List<PlateletVigilSchedule>? schedules,
    List<VigilReminderNotification>? scheduledReminders,
  }) {
    return PlateletVigilState(
      schedules: schedules ?? this.schedules,
      scheduledReminders: scheduledReminders ?? this.scheduledReminders,
    );
  }
}
