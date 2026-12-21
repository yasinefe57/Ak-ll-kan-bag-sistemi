/// Desteklenen çok yönlü bağış türleri (Tam Kan, Aferez, Plazma, TÜRKÖK).
enum DonationType {
  wholeBlood(
    label: 'Tam Kan',
    shortLabel: 'Tam Kan',
    clinicalNote: 'Erkeklerde 90 gün, kadınlarda 120 gün arayla yapılabilir.',
  ),
  plateletApheresis(
    label: 'Trombosit (Aferez)',
    shortLabel: 'Aferez',
    clinicalNote:
        'Trombosit bağışı 14 gün arayla, yılda en fazla 24 kez yapılabilir.',
  ),
  plasma(
    label: 'Plazma (Plazmaferez)',
    shortLabel: 'Plazma',
    clinicalNote:
        'Plazma bağışı 14 gün arayla yapılabilir; yanık ve pıhtılaşma tedavisinde kritiktir.',
  ),
  stemCellTurkok(
    label: 'Kök Hücre (TÜRKÖK)',
    shortLabel: 'TÜRKÖK',
    clinicalNote:
        '18–35 yaş arası sağlıklı bireyler HLA doku tipleme gönüllüsü olabilir.',
  );

  const DonationType({
    required this.label,
    required this.shortLabel,
    required this.clinicalNote,
  });

  final String label;
  final String shortLabel;
  final String clinicalNote;

  int cooldownDays({required bool isFemale}) {
    switch (this) {
      case DonationType.wholeBlood:
        return isFemale ? 120 : 90;
      case DonationType.plateletApheresis:
        return 14;
      case DonationType.plasma:
        return 14;
      case DonationType.stemCellTurkok:
        return 0;
    }
  }
}

/// Nadir kan grubu / antijen alt grupları (özel acil çağrı önceliği).
enum RareBloodSubgroup {
  none('Standart (Alt Grup Yok)', false),
  kellNeg('Kell Negatif (K-)', true),
  duffyNeg('Duffy Negatif (Fy(a-b-))', true),
  kiddNeg('Kidd Negatif (Jk(a-b-))', true),
  rhNull('Rh null (Altın Kan)', true),
  bombay('Bombay Fenotipi (Oh)', true),
  lutheranNeg('Lutheran Negatif (Lu(a-b-))', true);

  const RareBloodSubgroup(this.label, this.hasPriority);

  final String label;
  final bool hasPriority;
}

/// Tek bir bağış türü için dinamik uygunluk ve geri sayım sonucu.
class DonationTypeStatus {
  const DonationTypeStatus({
    required this.type,
    required this.isEligible,
    required this.remainingDays,
    required this.summary,
  });

  final DonationType type;
  final bool isEligible;
  final int remainingDays;
  final String summary;

  static DonationTypeStatus evaluate({
    required DonationType type,
    required bool isFemale,
    required bool baseMedicallyEligible,
    int? age,
    DateTime? lastDonationDate,
    DateTime? now,
  }) {
    if (!baseMedicallyEligible) {
      return DonationTypeStatus(
        type: type,
        isEligible: false,
        remainingDays: 0,
        summary: 'Tıbbi uygunluk engeli nedeniyle kapalı',
      );
    }

    if (type == DonationType.stemCellTurkok) {
      if (age != null && (age < 18 || age > 35)) {
        return DonationTypeStatus(
          type: type,
          isEligible: false,
          remainingDays: 0,
          summary: 'TÜRKÖK gönüllü kaydı 18–35 yaş aralığı içindir (Yaş: $age)',
        );
      }
      return DonationTypeStatus(
        type: type,
        isEligible: true,
        remainingDays: 0,
        summary: 'TÜRKÖK HLA doku tipleme gönüllülüğüne uygun',
      );
    }

    final cooldown = type.cooldownDays(isFemale: isFemale);
    if (lastDonationDate == null) {
      return DonationTypeStatus(
        type: type,
        isEligible: true,
        remainingDays: 0,
        summary: 'Şu an bağış yapmaya uygun (Aralık: $cooldown gün)',
      );
    }

    final current = now ?? DateTime.now();
    final elapsed = current.difference(lastDonationDate).inDays;
    final remaining = (cooldown - elapsed).clamp(0, cooldown);
    if (remaining == 0) {
      return DonationTypeStatus(
        type: type,
        isEligible: true,
        remainingDays: 0,
        summary: 'Bekleme süresi doldu • Bağışa uygun',
      );
    }
    return DonationTypeStatus(
      type: type,
      isEligible: false,
      remainingDays: remaining,
      summary: 'Sonraki bağış için $remaining gün kaldı',
    );
  }
}
