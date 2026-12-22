import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/blood_bank_models.dart';

class BloodBankState {
  const BloodBankState({
    required this.stocks,
    this.appointments = const [],
  });

  final List<BloodStockItem> stocks;
  final List<DonationAppointment> appointments;

  int get criticalCount =>
      stocks.where((s) => s.level == BloodStockLevel.critical).length;

  List<DonationAppointment> get activeAppointments =>
      appointments.where((a) => !a.isCancelled).toList();

  BloodBankState copyWith({
    List<BloodStockItem>? stocks,
    List<DonationAppointment>? appointments,
  }) {
    return BloodBankState(
      stocks: stocks ?? this.stocks,
      appointments: appointments ?? this.appointments,
    );
  }
}

class BloodBankNotifier extends StateNotifier<BloodBankState> {
  BloodBankNotifier()
      : super(
          const BloodBankState(
            stocks: [
              BloodStockItem(
                bloodGroup: '0-',
                fillPercent: 18,
                dailyNeedUnits: 42,
                note: 'Genel verici stoğu acil eşik altında',
              ),
              BloodStockItem(
                bloodGroup: 'A-',
                fillPercent: 24,
                dailyNeedUnits: 34,
                note: 'Bölge hastanelerinde yoğun cerrahi talep',
              ),
              BloodStockItem(
                bloodGroup: 'B-',
                fillPercent: 27,
                dailyNeedUnits: 19,
                note: 'Nadir negatif grup — öncelikli çağrı',
              ),
              BloodStockItem(
                bloodGroup: 'AB-',
                fillPercent: 35,
                dailyNeedUnits: 12,
                note: 'Düşük stok, planlı ameliyatlar için gerekli',
              ),
              BloodStockItem(
                bloodGroup: '0+',
                fillPercent: 48,
                dailyNeedUnits: 76,
                note: 'Günlük sirkülasyon yüksek, düzenli bağış gerekli',
              ),
              BloodStockItem(
                bloodGroup: 'A+',
                fillPercent: 52,
                dailyNeedUnits: 84,
                note: 'Orta seviye — hafta sonu öncesi destek önerilir',
              ),
              BloodStockItem(
                bloodGroup: 'B+',
                fillPercent: 68,
                dailyNeedUnits: 38,
                note: 'Mevcut stok 4 günlük ihtiyacı karşılıyor',
              ),
              BloodStockItem(
                bloodGroup: 'AB+',
                fillPercent: 79,
                dailyNeedUnits: 21,
                note: 'Yeterli seviye',
              ),
            ],
          ),
        );

  DonationAppointment bookAppointment({
    required String centerName,
    required String approximateArea,
    required DateTime date,
    required String timeSlot,
    required String bloodGroup,
    String donationTypeLabel = 'Tam Kan',
    bool syncWithMhrs = false,
  }) {
    final now = DateTime.now();
    final suffix = (now.millisecondsSinceEpoch % 9000) + 1000;
    final mhrsSuffix = (now.microsecondsSinceEpoch % 900000) + 100000;
    final appointment = DonationAppointment(
      id: 'apt-${now.millisecondsSinceEpoch}',
      code: 'AKB-$suffix',
      centerName: centerName,
      approximateArea: approximateArea,
      date: date,
      timeSlot: timeSlot,
      bloodGroup: bloodGroup,
      donationTypeLabel: donationTypeLabel,
      mhrsCode: syncWithMhrs ? 'MHRS-KB-${now.year}-$mhrsSuffix' : null,
    );
    state = state.copyWith(
      appointments: [appointment, ...state.appointments],
    );
    return appointment;
  }

  void cancelAppointment(String id) {
    state = state.copyWith(
      appointments: [
        for (final item in state.appointments)
          if (item.id == id) item.copyWith(isCancelled: true) else item,
      ],
    );
  }
}

final bloodBankProvider =
    StateNotifierProvider<BloodBankNotifier, BloodBankState>((ref) {
  return BloodBankNotifier();
});
