import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../donor/providers/donor_provider.dart';
import '../models/blood_bank_models.dart';
import '../services/trust_profile_storage.dart';

/// Randevu güvenlik katmanları tarafından fırlatılan kullanıcı dostu istisna.
class AppointmentGuardException implements Exception {
  const AppointmentGuardException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// No-Show (randevuya gelmeme) cezası değerlendirme sonucu.
class NoShowPenaltyResult {
  const NoShowPenaltyResult({
    required this.trustScore,
    required this.noShowCount,
    required this.isRestricted,
    required this.message,
    this.restrictedUntil,
  });

  final int trustScore;
  final int noShowCount;
  final bool isRestricted;
  final DateTime? restrictedUntil;
  final String message;
}

class BloodBankState {
  const BloodBankState({
    required this.stocks,
    this.appointments = const [],
    this.trustProfile = const DonorTrustProfile(),
    this.slotBookedOverrides = const {},
    this.waitlist = const [],
    this.alerts = const [],
  });

  final List<BloodStockItem> stocks;
  final List<DonationAppointment> appointments;
  final DonorTrustProfile trustProfile;
  final Map<String, int> slotBookedOverrides;
  final List<WaitlistEntry> waitlist;
  final List<AppointmentAlertNotification> alerts;

  int get criticalCount =>
      stocks.where((s) => s.level == BloodStockLevel.critical).length;

  int get totalAvailableUnits =>
      stocks.fold<int>(0, (sum, s) => sum + s.availableUnits);

  int get totalDailyNeedUnits =>
      stocks.fold<int>(0, (sum, s) => sum + s.dailyNeedUnits);

  int get averageFillPercent {
    if (stocks.isEmpty) return 0;
    final total = stocks.fold<int>(0, (sum, s) => sum + s.fillPercent);
    return (total / stocks.length).round();
  }

  /// Aktif (Onay Bekliyor veya Onaylı) randevular.
  List<DonationAppointment> get activeAppointments =>
      appointments.where((a) => a.isActive).toList();

  /// Tamamlanmış, iptal edilmiş veya no-show olmuş randevular.
  List<DonationAppointment> get closedAppointments =>
      appointments.where((a) => !a.isActive).toList();

  /// Gerçek (demo olmayan) aktif randevular — tekil aktif randevu kuralı için.
  List<DonationAppointment> get _realActiveAppointments =>
      appointments.where((a) => a.isActive && !a.isDemoSimulation).toList();

  bool get hasActiveAppointment => _realActiveAppointments.isNotEmpty;

  DonationAppointment? get primaryActiveAppointment =>
      _realActiveAppointments.isEmpty ? null : _realActiveAppointments.first;

  int get unreadAlertCount => alerts.where((a) => !a.isRead).length;

  static String buildDateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String buildSlotKey(
    String centerName,
    DateTime date,
    String timeSlot,
  ) =>
      '$centerName|${buildDateKey(date)}|$timeSlot';

  /// Dinamik kontenjan bilgisi. Demo için 11:00 ve 15:00 saatleri başlangıçta dolu gelir.
  SlotCapacityInfo getSlotCapacity({
    required String centerName,
    required DateTime date,
    required String timeSlot,
  }) {
    const capacity = BloodBankNotifier.defaultSlotCapacity;
    final key = buildSlotKey(centerName, date, timeSlot);
    final booked = slotBookedOverrides[key] ??
        _defaultInitialBookedCount(date: date, timeSlot: timeSlot);
    return SlotCapacityInfo(
      timeSlot: timeSlot,
      capacity: capacity,
      bookedCount: booked.clamp(0, capacity),
    );
  }

  static int _defaultInitialBookedCount({
    required DateTime date,
    required String timeSlot,
  }) {
    final isEvenDay = date.day.isEven;
    switch (timeSlot) {
      case '11:00':
        return BloodBankNotifier.defaultSlotCapacity; // Dolu
      case '15:00':
        return isEvenDay
            ? BloodBankNotifier.defaultSlotCapacity
            : BloodBankNotifier.defaultSlotCapacity - 1;
      case '13:30':
        return 2;
      case '09:30':
        return 1;
      default:
        return 0;
    }
  }

  bool isOnWaitlist({
    required String centerName,
    required DateTime date,
    required String timeSlot,
  }) {
    final key = buildSlotKey(centerName, date, timeSlot);
    return waitlist.any((w) => w.slotKey == key && !w.notified);
  }

  WaitlistEntry? findWaitlistEntry({
    required String centerName,
    required DateTime date,
    required String timeSlot,
  }) {
    final key = buildSlotKey(centerName, date, timeSlot);
    for (final w in waitlist) {
      if (w.slotKey == key && !w.notified) return w;
    }
    return null;
  }

  BloodBankState copyWith({
    List<BloodStockItem>? stocks,
    List<DonationAppointment>? appointments,
    DonorTrustProfile? trustProfile,
    Map<String, int>? slotBookedOverrides,
    List<WaitlistEntry>? waitlist,
    List<AppointmentAlertNotification>? alerts,
  }) {
    return BloodBankState(
      stocks: stocks ?? this.stocks,
      appointments: appointments ?? this.appointments,
      trustProfile: trustProfile ?? this.trustProfile,
      slotBookedOverrides: slotBookedOverrides ?? this.slotBookedOverrides,
      waitlist: waitlist ?? this.waitlist,
      alerts: alerts ?? this.alerts,
    );
  }
}

class BloodBankNotifier extends StateNotifier<BloodBankState> {
  BloodBankNotifier({
    void Function(DonorTrustProfile profile)? onTrustProfileChanged,
    TrustProfileStorage? storage,
  })  : _onTrustProfileChanged = onTrustProfileChanged,
        _storage = storage,
        super(
          BloodBankState(
            trustProfile: storage?.load() ?? const DonorTrustProfile(),
            appointments: [
              DonationAppointment(
                id: 'apt-hist-1',
                code: 'AKB-4821',
                centerName: 'Türk Kızılay Kadıköy Kan Bağışı Merkezi',
                approximateArea: 'Kadıköy / İstanbul',
                date: DateTime.now().subtract(const Duration(days: 112)),
                timeSlot: '10:30',
                bloodGroup: '0-',
                donationTypeLabel: 'Tam Kan',
                mhrsCode: 'MHRS-KB-2026-482109',
                status: AppointmentStatus.completed,
                isOtpVerified: true,
              ),
              DonationAppointment(
                id: 'apt-hist-2',
                code: 'AKB-3915',
                centerName: 'İstanbul Şehir Hastanesi Transfüzyon Merkezi',
                approximateArea: 'Başakşehir / İstanbul',
                date: DateTime.now().subtract(const Duration(days: 54)),
                timeSlot: '14:00',
                bloodGroup: '0-',
                donationTypeLabel: 'Aferez',
                mhrsCode: 'MHRS-KB-2026-391540',
                surgeryExchangeCode: 'TKS-2026-774',
                status: AppointmentStatus.cancelledByUser,
                isOtpVerified: true,
              ),
              DonationAppointment(
                id: 'apt-hist-3',
                code: 'AKB-2740',
                centerName: 'Şişli Hamidiye Etfal Kan Bağışı Birimi',
                approximateArea: 'Şişli / İstanbul',
                date: DateTime.now().subtract(const Duration(days: 28)),
                timeSlot: '15:00',
                bloodGroup: '0-',
                donationTypeLabel: 'Plazma',
                status: AppointmentStatus.noShow,
                isOtpVerified: true,
              ),
            ],
            stocks: const [
              BloodStockItem(
                bloodGroup: '0-',
                fillPercent: 18,
                dailyNeedUnits: 42,
                currentUnits: 113,
                capacityUnits: 630,
                note: 'Genel verici stoğu acil eşik altında',
              ),
              BloodStockItem(
                bloodGroup: 'A-',
                fillPercent: 24,
                dailyNeedUnits: 34,
                currentUnits: 122,
                capacityUnits: 510,
                note: 'Bölge hastanelerinde yoğun cerrahi talep',
              ),
              BloodStockItem(
                bloodGroup: 'B-',
                fillPercent: 27,
                dailyNeedUnits: 19,
                currentUnits: 77,
                capacityUnits: 285,
                note: 'Nadir negatif grup — öncelikli çağrı',
              ),
              BloodStockItem(
                bloodGroup: 'AB-',
                fillPercent: 35,
                dailyNeedUnits: 12,
                currentUnits: 63,
                capacityUnits: 180,
                note: 'Düşük stok, planlı ameliyatlar için gerekli',
              ),
              BloodStockItem(
                bloodGroup: '0+',
                fillPercent: 48,
                dailyNeedUnits: 76,
                currentUnits: 547,
                capacityUnits: 1140,
                note: 'Günlük sirkülasyon yüksek, düzenli bağış gerekli',
              ),
              BloodStockItem(
                bloodGroup: 'A+',
                fillPercent: 52,
                dailyNeedUnits: 84,
                currentUnits: 655,
                capacityUnits: 1260,
                note: 'Orta seviye — hafta sonu öncesi destek önerilir',
              ),
              BloodStockItem(
                bloodGroup: 'B+',
                fillPercent: 68,
                dailyNeedUnits: 38,
                currentUnits: 388,
                capacityUnits: 570,
                note: 'Mevcut stok 4 günlük ihtiyacı karşılıyor',
              ),
              BloodStockItem(
                bloodGroup: 'AB+',
                fillPercent: 79,
                dailyNeedUnits: 21,
                currentUnits: 249,
                capacityUnits: 315,
                note: 'Yeterli seviye',
              ),
            ],
          ),
        );

  static const int defaultSlotCapacity = 3;
  static const List<String> standardTimeSlots = <String>[
    '09:30',
    '11:00',
    '13:30',
    '15:00',
    '16:30',
  ];

  final void Function(DonorTrustProfile profile)? _onTrustProfileChanged;
  final TrustProfileStorage? _storage;

  /// Randevu oluşturur. No-show kısıtlaması (noShowCount >= 2 veya
  /// restrictedUntil > now) her koşulda zorunludur. [enforceGuards] true
  /// olduğunda ek olarak tekil aktif randevu, SMS OTP doğrulaması ve
  /// kontenjan kurallarını da zorunlu kılar.
  DonationAppointment bookAppointment({
    required String centerName,
    required String approximateArea,
    required DateTime date,
    required String timeSlot,
    required String bloodGroup,
    String donationTypeLabel = 'Tam Kan',
    bool syncWithMhrs = false,
    bool isOtpVerified = false,
    double? distanceKm,
    String? emergencyProtocolNo,
    String? surgeryExchangeCode,
    bool enforceGuards = false,
    bool isDemoSimulation = false,
    DateTime? now,
  }) {
    final currentNow = now ?? DateTime.now();

    // Kısıtlama kuralı gerçek randevularda hiçbir koşulda atlanamaz (erken kilit).
    if (!isDemoSimulation && state.trustProfile.isRestricted(now: currentNow)) {
      throw AppointmentGuardException(
        'Üst üste randevuya gelmediğiniz için '
        '${state.trustProfile.formattedRestrictedUntil}\'e kadar '
        'online randevu alamazsınız. Bağış için merkeze randevusuz başvurabilirsiniz.',
      );
    }

    if (enforceGuards && !isDemoSimulation) {
      if (state.hasActiveAppointment) {
        throw const AppointmentGuardException(
          'Mevcut aktif randevunuzu iptal etmeden yeni randevu alamazsınız.',
        );
      }
      if (!isOtpVerified) {
        throw const AppointmentGuardException(
          'Randevu kesinleşmeden önce 6 haneli SMS doğrulama kodu onaylanmalıdır.',
        );
      }
      final cap = state.getSlotCapacity(
        centerName: centerName,
        date: date,
        timeSlot: timeSlot,
      );
      if (cap.isFull) {
        throw const AppointmentGuardException(
          'Bu saat dolu. Yedek Sıraya Girerek boşluk açıldığında bildirim alabilirsiniz.',
        );
      }
    }

    final suffix = (currentNow.millisecondsSinceEpoch % 9000) + 1000;
    final mhrsSuffix = (currentNow.microsecondsSinceEpoch % 900000) + 100000;
    final appointment = DonationAppointment(
      id: isDemoSimulation
          ? 'demo-apt-${currentNow.millisecondsSinceEpoch}'
          : 'apt-${currentNow.millisecondsSinceEpoch}',
      code: isDemoSimulation ? 'DEMO-$suffix' : 'AKB-$suffix',
      centerName: centerName,
      approximateArea: approximateArea,
      date: date,
      timeSlot: timeSlot,
      bloodGroup: bloodGroup,
      donationTypeLabel: donationTypeLabel,
      mhrsCode: syncWithMhrs
          ? (isDemoSimulation
              ? 'DEMO-MHRS-${currentNow.year}-$mhrsSuffix'
              : 'MHRS-KB-${currentNow.year}-$mhrsSuffix')
          : null,
      surgeryExchangeCode:
          surgeryExchangeCode != null && surgeryExchangeCode.trim().isNotEmpty
              ? surgeryExchangeCode.trim().toUpperCase()
              : null,
      status: AppointmentStatus.pendingConfirmation,
      isOtpVerified: isOtpVerified,
      distanceKm: distanceKm,
      emergencyProtocolNo:
          emergencyProtocolNo != null && emergencyProtocolNo.trim().isNotEmpty
              ? emergencyProtocolNo.trim().toUpperCase()
              : null,
      isDemoSimulation: isDemoSimulation,
    );

    if (isDemoSimulation) {
      // Demo simülasyonu gerçek slot kontenjanını, bağış geçmişini veya
      // tıbbi bekleme sayacını değiştirmez; yalnızca demo kaydı olarak eklenir.
      state = state.copyWith(
        appointments: [appointment, ...state.appointments],
      );
      return appointment;
    }

    final slotKey = BloodBankState.buildSlotKey(centerName, date, timeSlot);
    final currentCap = state.getSlotCapacity(
      centerName: centerName,
      date: date,
      timeSlot: timeSlot,
    );
    final nextOverrides = Map<String, int>.from(state.slotBookedOverrides);
    nextOverrides[slotKey] =
        (currentCap.bookedCount + 1).clamp(0, defaultSlotCapacity);

    state = state.copyWith(
      appointments: [appointment, ...state.appointments],
      slotBookedOverrides: nextOverrides,
    );
    return appointment;
  }

  /// Katman 3 (MHRS Tarzı Onay): Kullanıcı "Geliyorum, Randevuyu Onayla" dediğinde.
  void confirmAttendance(String id, {DateTime? now}) {
    final currentNow = now ?? DateTime.now();
    state = state.copyWith(
      appointments: [
        for (final item in state.appointments)
          if (item.id == id && item.isActive)
            item.copyWith(
              status: AppointmentStatus.confirmed,
              confirmedAt: currentNow,
            )
          else
            item,
      ],
      alerts: [
        for (final alert in state.alerts)
          if (alert.appointmentId == id &&
              alert.type == AppointmentAlertType.confirmationReminder)
            alert.copyWith(isRead: true)
          else
            alert,
      ],
    );
  }

  /// Katman 3 (Simülasyon): Randevuya 12 saat kala onay bildirimini tetikler.
  void triggerTwelveHourReminderSimulation(String id, {DateTime? now}) {
    final currentNow = now ?? DateTime.now();
    DonationAppointment? target;
    final updatedAppointments = [
      for (final item in state.appointments)
        if (item.id == id && item.isPendingConfirmation)
          () {
            final next = item.copyWith(confirmationWindowOpen: true);
            target = next;
            return next;
          }()
        else
          item,
    ];
    if (target == null) return;

    final dateStr =
        '${target!.date.day.toString().padLeft(2, '0')}.${target!.date.month.toString().padLeft(2, '0')}.${target!.date.year}';
    final alert = AppointmentAlertNotification(
      id: 'alert-confirm-${target!.id}-${currentNow.millisecondsSinceEpoch}',
      type: AppointmentAlertType.confirmationReminder,
      title: 'Randevunuza 12 Saat Kaldı — Onay Bekliyor',
      message:
          '${target!.centerName} ($dateStr • ${target!.timeSlot}) randevunuza geleceğinizi onaylayın. Onaylanmayan randevular otomatik iptal edilir.',
      createdAt: currentNow,
      appointmentId: target!.id,
      centerName: target!.centerName,
      approximateArea: target!.approximateArea,
      date: target!.date,
      timeSlot: target!.timeSlot,
    );

    state = state.copyWith(
      appointments: updatedAppointments,
      alerts: [alert, ...state.alerts],
    );
  }

  /// Katman 3 (Otomatik İptal): Belirtilen sürede onay verilmeyen randevuyu düşürür,
  /// saat dilimini boşa çıkarır ve yedek listedekilere bildirim gönderir.
  void expireUnconfirmedAppointment(String id, {DateTime? now}) {
    final currentNow = now ?? DateTime.now();
    DonationAppointment? target;
    final updatedAppointments = [
      for (final item in state.appointments)
        if (item.id == id && item.isPendingConfirmation)
          () {
            target = item.copyWith(
              status: AppointmentStatus.cancelledUnconfirmed,
            );
            return target!;
          }()
        else
          item,
    ];
    if (target == null) return;

    final autoCancelAlert = AppointmentAlertNotification(
      id: 'alert-expired-${target!.id}-${currentNow.millisecondsSinceEpoch}',
      type: AppointmentAlertType.autoCancelled,
      title: 'Randevu Onaylanmadığı İçin İptal Edildi',
      message:
          '${target!.centerName} (${target!.timeSlot}) randevunuz 12 saat kala onaylanmadığı için otomatik iptal edildi ve slot boşa çıkarıldı.',
      createdAt: currentNow,
      appointmentId: target!.id,
      centerName: target!.centerName,
      approximateArea: target!.approximateArea,
      date: target!.date,
      timeSlot: target!.timeSlot,
    );

    _releaseSlotAndNotifyWaitlist(
      appointments: updatedAppointments,
      centerName: target!.centerName,
      approximateArea: target!.approximateArea,
      date: target!.date,
      timeSlot: target!.timeSlot,
      extraAlerts: [autoCancelAlert],
      now: currentNow,
    );
  }

  /// Kullanıcı tarafından manuel randevu iptali — slotu boşa çıkarır ve yedek listeyi bilgilendirir.
  void cancelAppointment(String id, {DateTime? now}) {
    final currentNow = now ?? DateTime.now();
    DonationAppointment? target;
    final updatedAppointments = [
      for (final item in state.appointments)
        if (item.id == id && item.isActive)
          () {
            target = item.copyWith(status: AppointmentStatus.cancelledByUser);
            return target!;
          }()
        else
          item,
    ];
    if (target == null) return;

    if (target!.isDemoSimulation) {
      state = state.copyWith(appointments: updatedAppointments);
      return;
    }

    _releaseSlotAndNotifyWaitlist(
      appointments: updatedAppointments,
      centerName: target!.centerName,
      approximateArea: target!.approximateArea,
      date: target!.date,
      timeSlot: target!.timeSlot,
      now: currentNow,
    );
  }

  /// Katman 4 (Yönetici / Test Aksiyonu): QR Okutuldu (Geldi).
  void markAppointmentArrived(String id) {
    final target = state.appointments.where((a) => a.id == id && a.isActive);
    if (target.isEmpty) return;

    final isDemo = target.first.isDemoSimulation;
    final updatedAppointments = [
      for (final item in state.appointments)
        if (item.id == id && item.isActive)
          item.copyWith(status: AppointmentStatus.completed)
        else
          item,
    ];

    if (isDemo) {
      state = state.copyWith(appointments: updatedAppointments);
      return;
    }

    final nextScore = (state.trustProfile.trustScore + 5).clamp(0, 100);
    final nextTrust = state.trustProfile.copyWith(trustScore: nextScore);

    state = state.copyWith(
      appointments: updatedAppointments,
      trustProfile: nextTrust,
    );
    _storage?.save(nextTrust);
    _onTrustProfileChanged?.call(nextTrust);
  }

  /// Katman 4 (No-Show Simülasyonu): Gelmeme cezası, güven puanı düşüşü (-25) ve
  /// 2. kez gelmeme durumunda 15 günlük online randevu kısıtlaması uygular.
  NoShowPenaltyResult? markAppointmentNoShow(String id, {DateTime? now}) {
    final currentNow = now ?? DateTime.now();
    DonationAppointment? target;
    final updatedAppointments = [
      for (final item in state.appointments)
        if (item.id == id && item.isActive)
          () {
            target = item.copyWith(status: AppointmentStatus.noShow);
            return target!;
          }()
        else
          item,
    ];
    if (target == null) return null;

    if (target!.isDemoSimulation) {
      state = state.copyWith(appointments: updatedAppointments);
      return NoShowPenaltyResult(
        trustScore: state.trustProfile.trustScore,
        noShowCount: state.trustProfile.noShowCount,
        isRestricted: state.trustProfile.isRestricted(now: currentNow),
        restrictedUntil: state.trustProfile.restrictedUntil,
        message:
            'Demo simülasyon randevusu kapatıldı. Gerçek güven puanınız ve geçmişiniz etkilenmedi.',
      );
    }

    final nextNoShow = state.trustProfile.noShowCount + 1;
    final nextScore = (state.trustProfile.trustScore - 25).clamp(0, 100);
    final DateTime? nextRestrictedUntil = nextNoShow >= 2
        ? currentNow.add(const Duration(days: 15))
        : state.trustProfile.restrictedUntil;

    final nextTrust = state.trustProfile.copyWith(
      trustScore: nextScore,
      noShowCount: nextNoShow,
      restrictedUntil: nextRestrictedUntil,
    );

    final isRestricted = nextTrust.isRestricted(now: currentNow);
    final message = isRestricted
        ? 'Üst üste randevuya gelmediğiniz için ${nextTrust.formattedRestrictedUntil} tarihine kadar online randevu alamazsınız. Güven puanınız: $nextScore. Bağış için merkeze randevusuz başvurabilirsiniz.'
        : 'Randevuya gelmediğiniz tespit edildi. Güven puanınız 25 puan düştü (Güncel: $nextScore). Bir kez daha iptal etmeden gelmezseniz 15 gün online randevu kısıtlaması uygulanacaktır.';

    final warningAlert = AppointmentAlertNotification(
      id: 'alert-noshow-${target!.id}-${currentNow.millisecondsSinceEpoch}',
      type: AppointmentAlertType.noShowWarning,
      title: isRestricted
          ? '15 Gün Online Randevu Kısıtlaması Uygulandı'
          : 'Uyarı: Randevuya Gelmeme (-25 Güven Puanı)',
      message: message,
      createdAt: currentNow,
      appointmentId: target!.id,
      centerName: target!.centerName,
      approximateArea: target!.approximateArea,
      date: target!.date,
      timeSlot: target!.timeSlot,
    );

    _releaseSlotAndNotifyWaitlist(
      appointments: updatedAppointments,
      centerName: target!.centerName,
      approximateArea: target!.approximateArea,
      date: target!.date,
      timeSlot: target!.timeSlot,
      trustProfile: nextTrust,
      extraAlerts: [warningAlert],
      now: currentNow,
    );
    _storage?.save(nextTrust);
    _onTrustProfileChanged?.call(nextTrust);

    return NoShowPenaltyResult(
      trustScore: nextScore,
      noShowCount: nextNoShow,
      isRestricted: isRestricted,
      restrictedUntil: nextRestrictedUntil,
      message: message,
    );
  }

  /// Sunum / test kolaylığı: Güven puanını 100'e, no-show sayacını 0'a döndürür
  /// ve 15 günlük online randevu kısıtlamasını tamamen kaldırır.
  void resetTrustProfile() {
    const cleanTrust = DonorTrustProfile(
      trustScore: 100,
      noShowCount: 0,
      restrictedUntil: null,
    );
    state = state.copyWith(trustProfile: cleanTrust);
    _storage?.clear();
    _onTrustProfileChanged?.call(cleanTrust);
  }

  /// Katman 5: Dolu bir saat dilimi için yedek sıraya (Waitlist) kayıt olur.
  WaitlistEntry joinWaitlist({
    required String centerName,
    required String approximateArea,
    required DateTime date,
    required String timeSlot,
    DateTime? now,
  }) {
    final existing = state.findWaitlistEntry(
      centerName: centerName,
      date: date,
      timeSlot: timeSlot,
    );
    if (existing != null) return existing;

    final currentNow = now ?? DateTime.now();
    final entry = WaitlistEntry(
      id: 'wl-${currentNow.millisecondsSinceEpoch}',
      centerName: centerName,
      approximateArea: approximateArea,
      date: date,
      timeSlot: timeSlot,
      createdAt: currentNow,
    );
    state = state.copyWith(waitlist: [entry, ...state.waitlist]);
    return entry;
  }

  /// Katman 5 (Demo / Test): Yedek listedeki bir saat diliminde başka bir bağışçının
  /// randevusunu iptal etmesini simüle ederek anlık "Boşluk Açıldı" bildirimi gönderir.
  void simulateWaitlistSlotOpening(String waitlistEntryId, {DateTime? now}) {
    final currentNow = now ?? DateTime.now();
    WaitlistEntry? entry;
    for (final w in state.waitlist) {
      if (w.id == waitlistEntryId && !w.notified) {
        entry = w;
        break;
      }
    }
    if (entry == null) return;

    _releaseSlotAndNotifyWaitlist(
      appointments: state.appointments,
      centerName: entry.centerName,
      approximateArea: entry.approximateArea,
      date: entry.date,
      timeSlot: entry.timeSlot,
      now: currentNow,
    );
  }

  void markAlertRead(String alertId) {
    state = state.copyWith(
      alerts: [
        for (final a in state.alerts)
          if (a.id == alertId) a.copyWith(isRead: true) else a,
      ],
    );
  }

  void markAllAlertsRead() {
    state = state.copyWith(
      alerts: [for (final a in state.alerts) a.copyWith(isRead: true)],
    );
  }

  void _releaseSlotAndNotifyWaitlist({
    required List<DonationAppointment> appointments,
    required String centerName,
    required String approximateArea,
    required DateTime date,
    required String timeSlot,
    DonorTrustProfile? trustProfile,
    List<AppointmentAlertNotification> extraAlerts = const [],
    required DateTime now,
  }) {
    final slotKey = BloodBankState.buildSlotKey(centerName, date, timeSlot);
    final currentCap = state.getSlotCapacity(
      centerName: centerName,
      date: date,
      timeSlot: timeSlot,
    );
    final nextOverrides = Map<String, int>.from(state.slotBookedOverrides);
    nextOverrides[slotKey] =
        (currentCap.bookedCount - 1).clamp(0, defaultSlotCapacity);

    final waitlistAlerts = <AppointmentAlertNotification>[];
    final updatedWaitlist = <WaitlistEntry>[];
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

    for (final w in state.waitlist) {
      if (w.slotKey == slotKey && !w.notified) {
        updatedWaitlist.add(w.copyWith(notified: true));
        waitlistAlerts.add(
          AppointmentAlertNotification(
            id: 'alert-waitlist-${w.id}-${now.millisecondsSinceEpoch}',
            type: AppointmentAlertType.waitlistSlotOpened,
            title: 'Boşluk Açıldı! ($timeSlot)',
            message:
                '$centerName için $dateStr • $timeSlot saatinde boşluk açıldı. Yedek sıranız geldi, hemen randevu oluşturabilirsiniz.',
            createdAt: now,
            centerName: centerName,
            approximateArea: approximateArea,
            date: date,
            timeSlot: timeSlot,
          ),
        );
      } else {
        updatedWaitlist.add(w);
      }
    }

    state = state.copyWith(
      appointments: appointments,
      trustProfile: trustProfile,
      slotBookedOverrides: nextOverrides,
      waitlist: updatedWaitlist,
      alerts: [...waitlistAlerts, ...extraAlerts, ...state.alerts],
    );
  }
}

final bloodBankProvider =
    StateNotifierProvider<BloodBankNotifier, BloodBankState>((ref) {
  return BloodBankNotifier(
    storage: const PlatformTrustProfileStorage(),
    onTrustProfileChanged: (trust) {
      ref.read(donorDashboardProvider.notifier).syncTrustProfile(
            trustScore: trust.trustScore,
            noShowCount: trust.noShowCount,
            restrictedUntil: trust.restrictedUntil,
          );
    },
  );
});
