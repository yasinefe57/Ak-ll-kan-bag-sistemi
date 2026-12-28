/// Kategori 1: Türkiye'de Nadir / Kritik Bulunan Standart Gruplar.
const List<String> kRareCriticalStandardBloodGroups = [
  '0 Rh- (Genel Verici - Kritik Stok)',
  'AB Rh- (Türkiye\'de En Nadir Standart Grup)',
  'B Rh- (Nadir Rh Negatif)',
  'A Rh- (Rh Negatif)',
];

/// Kategori 2: Ultra-Nadir Fenotipler & Özel Vakalar.
const List<String> kUltraRarePhenotypeBloodGroups = [
  '0- (Bombay Fenotipi - Oh)',
  'Rh-null (Altın Kan)',
  'Kell Negatif / Çoklu Antikor Pozitif',
];

/// Kategori başlıkları ve seçenekleriyle gruplu nadir kan grubu haritası.
const Map<String, List<String>> kCategorizedRareAutologousBloodGroups = {
  'Türkiye\'de Nadir / Kritik Bulunan Gruplar': kRareCriticalStandardBloodGroups,
  'Ultra-Nadir Fenotipler & Özel Vakalar': kUltraRarePhenotypeBloodGroups,
};

/// Yalnızca tıbbi olarak geçerli nadir/kritik kan grubu ve özel vaka seçenekleri.
const List<String> kRareAutologousBloodGroups = [
  ...kRareCriticalStandardBloodGroups,
  ...kUltraRarePhenotypeBloodGroups,
];

/// Otolog ünite kilidi oluşturmaya yetkili kurumsal/tıbbi roller.
const Set<String> kAutologousAuthorizedRoles = {
  'hospital',
  'doctor',
  'physician',
  'hekim',
  'blood_bank',
  'blood_center',
  'kan_merkezi',
  'admin',
};

/// Verilen rolün nadir vaka otolog kilidi modülüne erişim yetkisini doğrular.
bool isAuthorizedAutologousRole(String? role) {
  if (role == null) return false;
  return kAutologousAuthorizedRoles.contains(role.trim().toLowerCase());
}

enum AutologousStatus {
  scheduled('Planlandı'),
  collectedAndLocked('Alındı & Rezerve Kilitli'),
  readyForSurgery('Ameliyata Hazır'),
  used('Transfüze Edildi');

  const AutologousStatus(this.label);
  final String label;
}

class AutologousDonationRecord {
  const AutologousDonationRecord({
    required this.id,
    required this.maskedPatientName,
    required this.protocolNo,
    required this.bloodGroup,
    required this.plannedSurgeryDate,
    required this.unitBarcode,
    required this.collectedAt,
    required this.shelfLifeDays,
    required this.isReservationLocked,
    required this.hospitalName,
    required this.status,
  });

  final String id;
  final String maskedPatientName;
  final String protocolNo;
  final String bloodGroup;
  final DateTime plannedSurgeryDate;
  final String unitBarcode;
  final DateTime collectedAt;
  final int shelfLifeDays;
  final bool isReservationLocked;
  final String hospitalName;
  final AutologousStatus status;

  DateTime get expiryDate => collectedAt.add(Duration(days: shelfLifeDays));

  int remainingStorageDays([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final diff = expiryDate.difference(ref).inDays;
    return diff < 0 ? 0 : diff;
  }

  int daysUntilSurgery([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final diff = plannedSurgeryDate.difference(ref).inDays;
    return diff < 0 ? 0 : diff;
  }

  bool isAuthorizedForPatient(String candidateProtocolNo) =>
      !isReservationLocked ||
      candidateProtocolNo.trim().toUpperCase() ==
          protocolNo.trim().toUpperCase();
}
