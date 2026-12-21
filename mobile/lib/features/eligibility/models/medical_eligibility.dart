import 'donation_types.dart';

/// Tıbbi uygunluk sonucu (Türk Kızılay / Ulusal Kan Rehberi kriterleri).
enum MedicalEligibilityStatus {
  eligible('Bağışa Uygun'),
  temporaryDeferral('Geçici Erteleme'),
  permanentIneligible('Tıbbi Engel — Bağış Yapamaz');

  const MedicalEligibilityStatus(this.label);

  final String label;

  bool get canDonate => this == MedicalEligibilityStatus.eligible;
}

/// Kronik veya bulaşıcı tıbbi engel maddesi.
class MedicalConditionOption {
  const MedicalConditionOption({
    required this.id,
    required this.title,
    required this.detail,
    required this.isPermanent,
    this.deferralDays,
  });

  final String id;
  final String title;
  final String detail;
  final bool isPermanent;
  final int? deferralDays;
}

/// Hesap açarken sorulan kronik/kalıcı hastalık listesi.
const List<MedicalConditionOption> kChronicConditions = [
  MedicalConditionOption(
    id: 'hepatitis',
    title: 'Hepatit B veya Hepatit C',
    detail: 'Geçirilmiş veya aktif hepatit öyküsü kalıcı bağış engelidir.',
    isPermanent: true,
  ),
  MedicalConditionOption(
    id: 'hiv',
    title: 'HIV / AIDS veya Bulaşıcı Kan Hastalığı',
    detail: 'Kan yoluyla bulaşan kronik enfeksiyonlar kalıcı bağış engelidir.',
    isPermanent: true,
  ),
  MedicalConditionOption(
    id: 'heart_disease',
    title: 'Kalp / Damar Hastalığı veya İnme',
    detail: 'Koroner arter, kalp yetmezliği veya ritim bozukluğu bağışa engeldir.',
    isPermanent: true,
  ),
  MedicalConditionOption(
    id: 'cancer',
    title: 'Kanser (Malignite) Öyküsü',
    detail: 'Kanser tanısı veya tedavisi öyküsü kan bağışına engeldir.',
    isPermanent: true,
  ),
  MedicalConditionOption(
    id: 'insulin_diabetes',
    title: 'İnsülin Bağımlı Diyabet',
    detail: 'İnsülin kullanan diyabet hastaları kan bağışı yapamaz.',
    isPermanent: true,
  ),
  MedicalConditionOption(
    id: 'epilepsy_bleeding',
    title: 'Epilepsi veya Pıhtılaşma Bozukluğu',
    detail: 'Nöbet öyküsü veya kanama bozukluğu bağış güvenliğini riske atar.',
    isPermanent: true,
  ),
  MedicalConditionOption(
    id: 'organ_failure',
    title: 'Kronik Böbrek / Karaciğer Yetmezliği',
    detail: 'Kronik organ yetmezliği bulunan kişiler kan bağışçısı olamaz.',
    isPermanent: true,
  ),
];

/// Bağış öncesinde (anlık) sorulan geçici erteleme maddeleri.
const List<MedicalConditionOption> kPreDonationChecks = [
  MedicalConditionOption(
    id: 'recent_infection',
    title: 'Son 14 günde ateş, grip, enfeksiyon veya antibiyotik kullanımı',
    detail: 'İyileşme ve antibiyotik bitiminden sonra en az 14 gün beklenmelidir.',
    isPermanent: false,
    deferralDays: 14,
  ),
  MedicalConditionOption(
    id: 'recent_tattoo_piercing',
    title: 'Son 12 ayda dövme, piercing, akupunktur veya endoskopi',
    detail: 'Enfeksiyon pencere dönemi nedeniyle 12 ay (365 gün) bekleme gerekir.',
    isPermanent: false,
    deferralDays: 365,
  ),
  MedicalConditionOption(
    id: 'recent_surgery',
    title: 'Son 6 ayda büyük cerrahi operasyon veya kan nakli',
    detail: 'Operasyon sonrası iyileşme için en az 6 ay (180 gün) beklenmelidir.',
    isPermanent: false,
    deferralDays: 180,
  ),
  MedicalConditionOption(
    id: 'pregnancy_nursing',
    title: 'Gebelik veya son 6 ayda doğum / emzirme',
    detail: 'Anne ve bebek sağlığı için bu dönemde kan bağışı yapılamaz.',
    isPermanent: false,
    deferralDays: 180,
  ),
  MedicalConditionOption(
    id: 'recent_alcohol_meds',
    title: 'Son 48 saatte alkol veya kan sulandırıcı (aspirin vb.) kullanımı',
    detail: 'Kan kalitesi için en az 48 saat geçmesi gerekir.',
    isPermanent: false,
    deferralDays: 2,
  ),
  MedicalConditionOption(
    id: 'fatigue_fasting',
    title: 'Son 24 saatte yetersiz uyku, yoğun yorgunluk veya açlık',
    detail: 'Bağış öncesi dinlenmiş, tok ve bol sıvı almış olmanız gerekir.',
    isPermanent: false,
    deferralDays: 1,
  ),
];

/// Kullanıcının tıbbi tarama kaydı ve uygunluk hesaplayıcısı.
class MedicalScreeningProfile {
  const MedicalScreeningProfile({
    this.age,
    this.weightKg,
    this.isFemale = false,
    this.chronicConditionIds = const {},
    this.temporaryConditionIds = const {},
    this.isScreened = false,
    this.screenedAt,
    this.rareSubgroup = RareBloodSubgroup.none,
    this.turkokRegistered = false,
    this.lastDonationByType = const {},
  });

  final int? age;
  final double? weightKg;
  final bool isFemale;
  final Set<String> chronicConditionIds;
  final Set<String> temporaryConditionIds;
  final bool isScreened;
  final DateTime? screenedAt;
  final RareBloodSubgroup rareSubgroup;
  final bool turkokRegistered;
  final Map<DonationType, DateTime> lastDonationByType;

  /// Her bağış türü için ayrı tıbbi bekleme ve uygunluk sonucunu döndürür.
  List<DonationTypeStatus> evaluateDonationTypes({
    DateTime? fallbackWholeBloodDate,
    DateTime? now,
  }) {
    final baseOk = evaluate().canDonate;
    return [
      for (final type in DonationType.values)
        DonationTypeStatus.evaluate(
          type: type,
          isFemale: isFemale,
          baseMedicallyEligible: baseOk,
          age: age,
          lastDonationDate: lastDonationByType[type] ??
              (type == DonationType.wholeBlood ? fallbackWholeBloodDate : null),
          now: now,
        ),
    ];
  }

  /// Tıbbi uygunluk değerlendirme sonucu ve detaylı Türkçe gerekçeler.
  MedicalEligibilityResult evaluate() {
    final reasons = <String>[];
    var hasPermanent = false;
    var maxDeferralDays = 0;

    if (age != null) {
      if (age! < 18) {
        hasPermanent = true;
        reasons.add('18 yaşından küçük bireyler yasal olarak kan bağışı yapamaz.');
      } else if (age! > 65) {
        hasPermanent = true;
        reasons.add('65 yaş üstü bireyler rutin kan bağışı kriterlerinin dışındadır.');
      }
    }

    if (weightKg != null && weightKg! < 50) {
      reasons.add('Kan bağışı için vücut ağırlığı en az 50 kg olmalıdır (Girilen: ${weightKg!.toStringAsFixed(0)} kg).');
      if (maxDeferralDays < 30) maxDeferralDays = 30;
    }

    for (final id in chronicConditionIds) {
      final cond = kChronicConditions.where((c) => c.id == id).firstOrNull;
      if (cond != null) {
        hasPermanent = true;
        reasons.add('${cond.title}: ${cond.detail}');
      }
    }

    for (final id in temporaryConditionIds) {
      final cond = kPreDonationChecks.where((c) => c.id == id).firstOrNull;
      if (cond != null) {
        final days = cond.deferralDays ?? 14;
        if (days > maxDeferralDays) maxDeferralDays = days;
        reasons.add('${cond.title} ($days gün geçici erteleme).');
      }
    }

    if (hasPermanent) {
      return MedicalEligibilityResult(
        status: MedicalEligibilityStatus.permanentIneligible,
        reasons: reasons,
        deferralDays: null,
      );
    }

    if (reasons.isNotEmpty) {
      return MedicalEligibilityResult(
        status: MedicalEligibilityStatus.temporaryDeferral,
        reasons: reasons,
        deferralDays: maxDeferralDays,
      );
    }

    return const MedicalEligibilityResult(
      status: MedicalEligibilityStatus.eligible,
      reasons: [],
      deferralDays: 0,
    );
  }

  MedicalScreeningProfile copyWith({
    int? age,
    double? weightKg,
    bool? isFemale,
    Set<String>? chronicConditionIds,
    Set<String>? temporaryConditionIds,
    bool? isScreened,
    DateTime? screenedAt,
    RareBloodSubgroup? rareSubgroup,
    bool? turkokRegistered,
    Map<DonationType, DateTime>? lastDonationByType,
  }) {
    return MedicalScreeningProfile(
      age: age ?? this.age,
      weightKg: weightKg ?? this.weightKg,
      isFemale: isFemale ?? this.isFemale,
      chronicConditionIds: chronicConditionIds ?? this.chronicConditionIds,
      temporaryConditionIds:
          temporaryConditionIds ?? this.temporaryConditionIds,
      isScreened: isScreened ?? this.isScreened,
      screenedAt: screenedAt ?? this.screenedAt,
      rareSubgroup: rareSubgroup ?? this.rareSubgroup,
      turkokRegistered: turkokRegistered ?? this.turkokRegistered,
      lastDonationByType: lastDonationByType ?? this.lastDonationByType,
    );
  }
}

class MedicalEligibilityResult {
  const MedicalEligibilityResult({
    required this.status,
    required this.reasons,
    this.deferralDays,
  });

  final MedicalEligibilityStatus status;
  final List<String> reasons;
  final int? deferralDays;

  bool get canDonate => status.canDonate;
}
