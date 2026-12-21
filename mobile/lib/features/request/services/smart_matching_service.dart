import '../../blood_bank/models/blood_bank_models.dart';
import '../../eligibility/models/donation_types.dart';
import '../models/blood_request_model.dart';

/// Kademeli çağrı dalgaları (1. Dalga: 0–5 km, 2. Dalga: 5–15 km).
enum MatchWave {
  wave1(
    waveNumber: 1,
    label: '1. Dalga (0–5 km)',
    description: 'En yüksek skorlu yakın donörlere anında bildirim',
    minKm: 0,
    maxKm: 5,
  ),
  wave2(
    waveNumber: 2,
    label: '2. Dalga (5–15 km)',
    description: '1. dalgada yeterli onay gelmezse genişletilmiş yarıçap',
    minKm: 5,
    maxKm: 15,
  );

  const MatchWave({
    required this.waveNumber,
    required this.label,
    required this.description,
    required this.minKm,
    required this.maxKm,
  });

  final int waveNumber;
  final String label;
  final String description;
  final double minKm;
  final double maxKm;
}

/// KVKK uyumlu aday bağışçı profili (açık ad, telefon ve adres içermez).
class SmartDonorCandidate {
  const SmartDonorCandidate({
    required this.id,
    required this.maskedName,
    required this.bloodGroup,
    required this.distanceKm,
    required this.estimatedMinutes,
    required this.isMedicallyEligible,
    required this.cooldownRemainingDays,
    required this.callsLast7Days,
    required this.responseRate,
    this.rareSubgroup = RareBloodSubgroup.none,
  });

  final String id;
  final String maskedName;
  final String bloodGroup;
  final double distanceKm;
  final int estimatedMinutes;
  final bool isMedicallyEligible;
  final int cooldownRemainingDays;
  final int callsLast7Days;
  final double responseRate;
  final RareBloodSubgroup rareSubgroup;

  bool get canBeCalled => isMedicallyEligible && cooldownRemainingDays <= 0;
}

/// Çok kriterli puanlama sonucu oluşan eşleşme kaydı.
class SmartMatchedDonor {
  const SmartMatchedDonor({
    required this.candidate,
    required this.totalScore,
    required this.wave,
    required this.isExactBloodMatch,
    required this.isRareSubgroupMatch,
    required this.distanceScore,
    required this.bloodScore,
    required this.eligibilityScore,
    required this.fatigueScore,
  });

  final SmartDonorCandidate candidate;
  final double totalScore;
  final MatchWave wave;
  final bool isExactBloodMatch;
  final bool isRareSubgroupMatch;
  final double distanceScore;
  final double bloodScore;
  final double eligibilityScore;
  final double fatigueScore;

  int get roundedScore => totalScore.round().clamp(0, 100);
}

/// 1. ve 2. dalga çağrı dağıtım planı.
class WaveDispatchPlan {
  const WaveDispatchPlan({
    required this.targetBloodGroup,
    required this.urgency,
    required this.requiredRareSubgroup,
    required this.wave1Donors,
    required this.wave2Donors,
    required this.excludedIneligibleCount,
  });

  final String targetBloodGroup;
  final RequestUrgency urgency;
  final RareBloodSubgroup requiredRareSubgroup;
  final List<SmartMatchedDonor> wave1Donors;
  final List<SmartMatchedDonor> wave2Donors;
  final int excludedIneligibleCount;

  int get totalEligibleMatches => wave1Donors.length + wave2Donors.length;
}

/// Çok kriterli Akıllı Donör Eşleştirme Skoru ve Kademeli Dalga Motoru.
class SmartMatchingService {
  const SmartMatchingService._();

  /// İstenen kan grubuna göre uyumlu verici gruplarını döndürür (RBC matrisi).
  static Set<String> compatibleDonorGroups(String recipientBloodGroup) {
    final info = BloodCompatibilityInfo.table[recipientBloodGroup];
    if (info == null) return {recipientBloodGroup};
    return info.canReceiveFrom.toSet();
  }

  /// Aday havuzunu tıbbi uygunluk, kan/nadir alt grup uyumu, mesafe/ETA ve
  /// bildirim yorgunluğu kriterlerine göre 0–100 arasında puanlar ve
  /// 1. Dalga (0–5 km) ile 2. Dalga (5–15 km) olarak dağıtır.
  static WaveDispatchPlan buildWavePlan({
    required String targetBloodGroup,
    required RequestUrgency urgency,
    RareBloodSubgroup requiredRareSubgroup = RareBloodSubgroup.none,
    List<SmartDonorCandidate>? candidates,
  }) {
    final pool = candidates ?? sampleCandidatePool;
    final compatible = compatibleDonorGroups(targetBloodGroup);

    int excludedCount = 0;
    final matched = <SmartMatchedDonor>[];

    for (final donor in pool) {
      if (!donor.canBeCalled) {
        excludedCount++;
        continue;
      }
      if (!compatible.contains(donor.bloodGroup)) {
        continue;
      }
      if (donor.distanceKm > MatchWave.wave2.maxKm) {
        continue;
      }

      // 1) Mesafe ve ETA skoru (max 35 puan)
      final distFactor = (1.0 - (donor.distanceKm / 15.0)).clamp(0.0, 1.0);
      final etaFactor = (1.0 - (donor.estimatedMinutes / 45.0)).clamp(0.0, 1.0);
      final distanceScore = (distFactor * 23.0) + (etaFactor * 12.0);

      // 2) Kan grubu ve nadir alt grup tam uyumu (max 30 puan)
      final isExactBlood = donor.bloodGroup == targetBloodGroup;
      final isRareMatch = requiredRareSubgroup != RareBloodSubgroup.none &&
          donor.rareSubgroup == requiredRareSubgroup;

      double bloodScore;
      if (requiredRareSubgroup != RareBloodSubgroup.none) {
        bloodScore = (isExactBlood ? 20.0 : 12.0) + (isRareMatch ? 10.0 : 0.0);
      } else {
        bloodScore = isExactBlood ? 30.0 : 20.0;
      }

      // 3) Tıbbi uygunluk & geçmiş yanıt güvenilirliği (max 20 puan)
      final urgencyWeight = switch (urgency) {
        RequestUrgency.critical => 1.0,
        RequestUrgency.urgent => 0.95,
        RequestUrgency.normal => 0.90,
      };
      final eligibilityScore =
          (8.0 + (donor.responseRate.clamp(0.0, 1.0) * 12.0)) * urgencyWeight;

      // 4) Bildirim yorgunluğu skoru (max 15 puan; son 7 günde az çağrı = yüksek skor)
      final fatiguePenalty = donor.callsLast7Days * 3.5;
      final fatigueScore = (15.0 - fatiguePenalty).clamp(0.0, 15.0);

      final total =
          (distanceScore + bloodScore + eligibilityScore + fatigueScore)
              .clamp(0.0, 100.0);

      final wave = donor.distanceKm <= MatchWave.wave1.maxKm
          ? MatchWave.wave1
          : MatchWave.wave2;

      matched.add(
        SmartMatchedDonor(
          candidate: donor,
          totalScore: double.parse(total.toStringAsFixed(1)),
          wave: wave,
          isExactBloodMatch: isExactBlood,
          isRareSubgroupMatch: isRareMatch,
          distanceScore: double.parse(distanceScore.toStringAsFixed(1)),
          bloodScore: double.parse(bloodScore.toStringAsFixed(1)),
          eligibilityScore: double.parse(eligibilityScore.toStringAsFixed(1)),
          fatigueScore: double.parse(fatigueScore.toStringAsFixed(1)),
        ),
      );
    }

    int compareMatched(SmartMatchedDonor a, SmartMatchedDonor b) {
      final scoreCmp = b.totalScore.compareTo(a.totalScore);
      if (scoreCmp != 0) return scoreCmp;
      return a.candidate.distanceKm.compareTo(b.candidate.distanceKm);
    }

    final wave1 = matched.where((m) => m.wave == MatchWave.wave1).toList()
      ..sort(compareMatched);
    final wave2 = matched.where((m) => m.wave == MatchWave.wave2).toList()
      ..sort(compareMatched);

    return WaveDispatchPlan(
      targetBloodGroup: targetBloodGroup,
      urgency: urgency,
      requiredRareSubgroup: requiredRareSubgroup,
      wave1Donors: wave1,
      wave2Donors: wave2,
      excludedIneligibleCount: excludedCount,
    );
  }

  /// Demo ve çevrimdışı önizleme için KVKK maskeli bölgesel bağışçı havuzu.
  static const List<SmartDonorCandidate> sampleCandidatePool = [
    SmartDonorCandidate(
      id: 'dn-101',
      maskedName: 'A*** Y***',
      bloodGroup: '0-',
      distanceKm: 1.4,
      estimatedMinutes: 6,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 0,
      responseRate: 0.96,
      rareSubgroup: RareBloodSubgroup.kellNeg,
    ),
    SmartDonorCandidate(
      id: 'dn-102',
      maskedName: 'M*** K***',
      bloodGroup: '0-',
      distanceKm: 3.1,
      estimatedMinutes: 11,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 1,
      responseRate: 0.89,
    ),
    SmartDonorCandidate(
      id: 'dn-103',
      maskedName: 'S*** D***',
      bloodGroup: 'A+',
      distanceKm: 2.2,
      estimatedMinutes: 8,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 0,
      responseRate: 0.94,
    ),
    SmartDonorCandidate(
      id: 'dn-104',
      maskedName: 'E*** T***',
      bloodGroup: 'A-',
      distanceKm: 2.8,
      estimatedMinutes: 10,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 1,
      responseRate: 0.86,
    ),
    SmartDonorCandidate(
      id: 'dn-105',
      maskedName: 'H*** Ç***',
      bloodGroup: 'B+',
      distanceKm: 3.9,
      estimatedMinutes: 13,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 0,
      responseRate: 0.91,
    ),
    SmartDonorCandidate(
      id: 'dn-106',
      maskedName: 'Z*** Ö***',
      bloodGroup: '0+',
      distanceKm: 4.4,
      estimatedMinutes: 15,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 2,
      responseRate: 0.82,
    ),
    SmartDonorCandidate(
      id: 'dn-107',
      maskedName: 'K*** B***',
      bloodGroup: '0-',
      distanceKm: 7.2,
      estimatedMinutes: 21,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 0,
      responseRate: 0.92,
    ),
    SmartDonorCandidate(
      id: 'dn-108',
      maskedName: 'F*** A***',
      bloodGroup: 'A+',
      distanceKm: 8.6,
      estimatedMinutes: 24,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 1,
      responseRate: 0.85,
    ),
    SmartDonorCandidate(
      id: 'dn-109',
      maskedName: 'N*** S***',
      bloodGroup: 'B-',
      distanceKm: 9.8,
      estimatedMinutes: 26,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 0,
      responseRate: 0.88,
      rareSubgroup: RareBloodSubgroup.duffyNeg,
    ),
    SmartDonorCandidate(
      id: 'dn-110',
      maskedName: 'O*** G***',
      bloodGroup: 'AB-',
      distanceKm: 11.4,
      estimatedMinutes: 30,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 0,
      responseRate: 0.90,
    ),
    SmartDonorCandidate(
      id: 'dn-111',
      maskedName: 'C*** P***',
      bloodGroup: 'AB+',
      distanceKm: 12.1,
      estimatedMinutes: 32,
      isMedicallyEligible: true,
      cooldownRemainingDays: 0,
      callsLast7Days: 1,
      responseRate: 0.84,
    ),
    // Bekleme süresi dolmamış bağışçı (otomatik filtrelenir)
    SmartDonorCandidate(
      id: 'dn-112',
      maskedName: 'R*** V***',
      bloodGroup: '0-',
      distanceKm: 0.9,
      estimatedMinutes: 4,
      isMedicallyEligible: true,
      cooldownRemainingDays: 38,
      callsLast7Days: 0,
      responseRate: 0.99,
    ),
  ];
}
