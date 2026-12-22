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
  });

  final String bloodGroup;
  final int fillPercent;
  final int dailyNeedUnits;
  final String note;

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
    this.isCancelled = false,
  });

  final String id;
  final String code;
  final String centerName;
  final String approximateArea;
  final DateTime date;
  final String timeSlot;
  final String bloodGroup;
  final String donationTypeLabel;
  final String? mhrsCode;
  final bool isCancelled;

  DonationAppointment copyWith({bool? isCancelled}) {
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
      isCancelled: isCancelled ?? this.isCancelled,
    );
  }
}
