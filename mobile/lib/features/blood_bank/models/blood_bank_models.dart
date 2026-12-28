import 'dart:math' as math;

enum BloodStockLevel {
  critical('Kritik Seviye'),
  low('Düşük Stok'),
  sufficient('Yeterli');

  const BloodStockLevel(this.label);
  final String label;
}

class BloodStockItem {
  const BloodStockItem({
    required this.bloodGroup,
    required this.fillPercent,
    required this.dailyNeedUnits,
    required this.note,
    this.currentUnits,
    this.capacityUnits,
  });

  final String bloodGroup;
  final int fillPercent;
  final int dailyNeedUnits;
  final String note;

  /// Ulusal merkezlerdeki mevcut ünite sayısı (operasyonel Bakanlık görünümü).
  final int? currentUnits;

  /// Hedef tampon stok kapasitesi (ünite).
  final int? capacityUnits;

  int get targetCapacityUnits => capacityUnits ?? (dailyNeedUnits * 15);

  int get availableUnits =>
      currentUnits ?? ((targetCapacityUnits * fillPercent) / 100).round();

  double get estimatedCoverDays =>
      dailyNeedUnits <= 0 ? 0 : availableUnits / dailyNeedUnits;

  BloodStockLevel get level {
    if (fillPercent <= 28) return BloodStockLevel.critical;
    if (fillPercent <= 55) return BloodStockLevel.low;
    return BloodStockLevel.sufficient;
  }
}

class BloodCompatibilityInfo {
  const BloodCompatibilityInfo({
    required this.bloodGroup,
    required this.canDonateTo,
    required this.canReceiveFrom,
    required this.clinicalNote,
  });

  final String bloodGroup;
  final List<String> canDonateTo;
  final List<String> canReceiveFrom;
  final String clinicalNote;

  /// Klinik eritrosit (RBC) uyumluluk tablosu.
  static const Map<String, BloodCompatibilityInfo> table = {
    '0-': BloodCompatibilityInfo(
      bloodGroup: '0-',
      canDonateTo: ['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
      canReceiveFrom: ['0-'],
      clinicalNote:
          'Genel verici (acil travma vakalarında ilk tercih). Yalnızca 0- gruptan kan alabilir.',
    ),
    '0+': BloodCompatibilityInfo(
      bloodGroup: '0+',
      canDonateTo: ['0+', 'A+', 'B+', 'AB+'],
      canReceiveFrom: ['0-', '0+'],
      clinicalNote:
          'Türkiye\'de en yaygın kan gruplarından biridir; tüm Rh(+) hastalara verilebilir.',
    ),
    'A-': BloodCompatibilityInfo(
      bloodGroup: 'A-',
      canDonateTo: ['A-', 'A+', 'AB-', 'AB+'],
      canReceiveFrom: ['0-', 'A-'],
      clinicalNote:
          'Rh(-) stoklarında sık ihtiyaç duyulan nadir gruplardandır.',
    ),
    'A+': BloodCompatibilityInfo(
      bloodGroup: 'A+',
      canDonateTo: ['A+', 'AB+'],
      canReceiveFrom: ['0-', '0+', 'A-', 'A+'],
      clinicalNote:
          'Türkiye\'de en yüksek nüfus oranına sahip kan grubudur; günlük talep yüksektir.',
    ),
    'B-': BloodCompatibilityInfo(
      bloodGroup: 'B-',
      canDonateTo: ['B-', 'B+', 'AB-', 'AB+'],
      canReceiveFrom: ['0-', 'B-'],
      clinicalNote:
          'Nadir bulunan negatif gruptur; düzenli bağışçı desteği kritik önem taşır.',
    ),
    'B+': BloodCompatibilityInfo(
      bloodGroup: 'B+',
      canDonateTo: ['B+', 'AB+'],
      canReceiveFrom: ['0-', '0+', 'B-', 'B+'],
      clinicalNote: 'B+ ve AB+ alıcılar için uyumludur.',
    ),
    'AB-': BloodCompatibilityInfo(
      bloodGroup: 'AB-',
      canDonateTo: ['AB-', 'AB+'],
      canReceiveFrom: ['0-', 'A-', 'B-', 'AB-'],
      clinicalNote:
          'En nadir kan grubudur; plazma bağışında genel verici olarak yüksek değer taşır.',
    ),
    'AB+': BloodCompatibilityInfo(
      bloodGroup: 'AB+',
      canDonateTo: ['AB+'],
      canReceiveFrom: ['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
      clinicalNote:
          'Eritrosit açısından genel alıcıdır; plazma bağışı tüm gruplara verilebilir.',
    ),
  };
}

/// Randevunun yaşam döngüsü statüsü (MHRS tarzı onay + No-Show denetimi).
enum AppointmentStatus {
  pendingConfirmation('Onay Bekliyor'),
  confirmed('Onaylandı'),
  completed('Tamamlandı'),
  cancelledByUser('İptal Edildi'),
  cancelledUnconfirmed('İptal Edildi'),
  noShow('Gelinmedi');

  const AppointmentStatus(this.label);
  final String label;

  bool get isActive =>
      this == AppointmentStatus.pendingConfirmation ||
      this == AppointmentStatus.confirmed;
}

class DonationAppointment {
  const DonationAppointment({
    required this.id,
    required this.code,
    required this.centerName,
    required this.approximateArea,
    required this.date,
    required this.timeSlot,
    required this.bloodGroup,
    this.donationTypeLabel = 'Tam Kan',
    this.mhrsCode,
    this.surgeryExchangeCode,
    bool isCancelled = false,
    AppointmentStatus? status,
    this.confirmationWindowOpen = false,
    this.isOtpVerified = false,
    this.distanceKm,
    this.confirmedAt,
    this.emergencyProtocolNo,
    this.isDemoSimulation = false,
  }) : status = status ??
            (isCancelled
                ? AppointmentStatus.cancelledByUser
                : AppointmentStatus.pendingConfirmation);

  final String id;
  final String code;
  final String centerName;
  final String approximateArea;
  final DateTime date;
  final String timeSlot;
  final String bloodGroup;
  final String donationTypeLabel;
  final String? mhrsCode;
  final String? surgeryExchangeCode;
  final AppointmentStatus status;
  final bool confirmationWindowOpen;
  final bool isOtpVerified;
  final double? distanceKm;
  final DateTime? confirmedAt;
  final String? emergencyProtocolNo;
  final bool isDemoSimulation;

  bool get isActive => status.isActive;

  bool get isCancelled =>
      status == AppointmentStatus.cancelledByUser ||
      status == AppointmentStatus.cancelledUnconfirmed ||
      status == AppointmentStatus.noShow;

  bool get isPendingConfirmation =>
      status == AppointmentStatus.pendingConfirmation;

  bool get isConfirmed => status == AppointmentStatus.confirmed;

  String get dateKey =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  DateTime get appointmentDateTime {
    final parts = timeSlot.split(':');
    final hour = parts.isNotEmpty ? (int.tryParse(parts[0]) ?? 9) : 9;
    final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  /// Randevuya 12 saat veya daha az kaldığında ya da simülasyon tetiklendiğinde true döner.
  bool isWithinConfirmationWindow({DateTime? now}) {
    if (confirmationWindowOpen) return true;
    final ref = now ?? DateTime.now();
    final diff = appointmentDateTime.difference(ref);
    return !diff.isNegative && diff <= const Duration(hours: 12);
  }

  DonationAppointment copyWith({
    bool? isCancelled,
    AppointmentStatus? status,
    bool? confirmationWindowOpen,
    bool? isOtpVerified,
    double? distanceKm,
    DateTime? confirmedAt,
    String? emergencyProtocolNo,
    String? surgeryExchangeCode,
    bool? isDemoSimulation,
  }) {
    final nextStatus = status ??
        (isCancelled == true
            ? AppointmentStatus.cancelledByUser
            : this.status);
    return DonationAppointment(
      id: id,
      code: code,
      centerName: centerName,
      approximateArea: approximateArea,
      date: date,
      timeSlot: timeSlot,
      bloodGroup: bloodGroup,
      donationTypeLabel: donationTypeLabel,
      mhrsCode: mhrsCode,
      surgeryExchangeCode: surgeryExchangeCode ?? this.surgeryExchangeCode,
      status: nextStatus,
      confirmationWindowOpen:
          confirmationWindowOpen ?? this.confirmationWindowOpen,
      isOtpVerified: isOtpVerified ?? this.isOtpVerified,
      distanceKm: distanceKm ?? this.distanceKm,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      emergencyProtocolNo: emergencyProtocolNo ?? this.emergencyProtocolNo,
      isDemoSimulation: isDemoSimulation ?? this.isDemoSimulation,
    );
  }
}

/// Saat dilimi dinamik kontenjan durumu.
class SlotCapacityInfo {
  const SlotCapacityInfo({
    required this.timeSlot,
    required this.capacity,
    required this.bookedCount,
  });

  final String timeSlot;
  final int capacity;
  final int bookedCount;

  int get remaining => (capacity - bookedCount).clamp(0, capacity);
  bool get isFull => bookedCount >= capacity;
}

/// Dolu saat dilimi için yedek liste (Waitlist) kaydı.
class WaitlistEntry {
  const WaitlistEntry({
    required this.id,
    required this.centerName,
    required this.approximateArea,
    required this.date,
    required this.timeSlot,
    required this.createdAt,
    this.notified = false,
  });

  final String id;
  final String centerName;
  final String approximateArea;
  final DateTime date;
  final String timeSlot;
  final DateTime createdAt;
  final bool notified;

  String get dateKey =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String get slotKey => '$centerName|$dateKey|$timeSlot';

  WaitlistEntry copyWith({bool? notified}) {
    return WaitlistEntry(
      id: id,
      centerName: centerName,
      approximateArea: approximateArea,
      date: date,
      timeSlot: timeSlot,
      createdAt: createdAt,
      notified: notified ?? this.notified,
    );
  }
}

/// Randevu ve yedek liste kaynaklı uygulama içi bildirim türleri.
enum AppointmentAlertType {
  confirmationReminder('Randevu Onay Hatırlatması'),
  waitlistSlotOpened('Boşluk Açıldı'),
  noShowWarning('Güven Puanı Uyarısı'),
  autoCancelled('Otomatik İptal');

  const AppointmentAlertType(this.label);
  final String label;
}

/// Bildirimler ekranında gösterilen randevu / yedek liste bildirimi.
class AppointmentAlertNotification {
  const AppointmentAlertNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.appointmentId,
    this.centerName,
    this.approximateArea,
    this.date,
    this.timeSlot,
    this.isRead = false,
  });

  final String id;
  final AppointmentAlertType type;
  final String title;
  final String message;
  final DateTime createdAt;
  final String? appointmentId;
  final String? centerName;
  final String? approximateArea;
  final DateTime? date;
  final String? timeSlot;
  final bool isRead;

  AppointmentAlertNotification copyWith({bool? isRead}) {
    return AppointmentAlertNotification(
      id: id,
      type: type,
      title: title,
      message: message,
      createdAt: createdAt,
      appointmentId: appointmentId,
      centerName: centerName,
      approximateArea: approximateArea,
      date: date,
      timeSlot: timeSlot,
      isRead: isRead ?? this.isRead,
    );
  }
}

/// Bağışçı güven puanı, no-show sayacı ve 15 günlük online kısıtlama bilgisi.
class DonorTrustProfile {
  const DonorTrustProfile({
    this.trustScore = 100,
    this.noShowCount = 0,
    this.restrictedUntil,
  });

  final int trustScore;
  final int noShowCount;
  final DateTime? restrictedUntil;

  bool isRestricted({DateTime? now}) {
    if (noShowCount >= 2) return true;
    final until = restrictedUntil;
    if (until == null) return false;
    return until.isAfter(now ?? DateTime.now());
  }

  String get formattedRestrictedUntil {
    final d = restrictedUntil ??
        (noShowCount >= 2 ? DateTime.now().add(const Duration(days: 15)) : null);
    if (d == null) return '';
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }

  DonorTrustProfile copyWith({
    int? trustScore,
    int? noShowCount,
    DateTime? restrictedUntil,
    bool clearRestriction = false,
  }) {
    return DonorTrustProfile(
      trustScore: trustScore ?? this.trustScore,
      noShowCount: noShowCount ?? this.noShowCount,
      restrictedUntil:
          clearRestriction ? null : (restrictedUntil ?? this.restrictedUntil),
    );
  }
}

/// Mesafe ve zaman tutarlılığı kontrolü yardımcıları.
class AppointmentDistanceGuard {
  static const double farDistanceThresholdKm = 100.0;

  static double haversineKm({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final rLat1 = _degToRad(lat1);
    final rLat2 = _degToRad(lat2);

    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rLat1) *
            math.cos(rLat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
    return double.parse((earthRadiusKm * c).toStringAsFixed(1));
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// Mesafe 100 km'den fazlaysa ve "Bugün" tarihli bir saat seçildiyse true döner.
  static bool requiresConfirmation({
    required double? distanceKm,
    required int dayOffset,
  }) {
    if (distanceKm == null) return false;
    return distanceKm > farDistanceThresholdKm && dayOffset == 0;
  }
}
