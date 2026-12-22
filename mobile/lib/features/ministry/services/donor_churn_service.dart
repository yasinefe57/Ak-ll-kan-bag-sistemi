import '../../../core/security/privacy_masker.dart';

enum ChurnRiskLevel {
  low('Düşük Kayıp Riski'),
  medium('Orta Kayıp Riski'),
  high('Yüksek Kayıp Riski');

  const ChurnRiskLevel(this.label);

  final String label;
}

class DonorChurnCandidate {
  const DonorChurnCandidate({
    required this.donorId,
    required this.maskedName,
    required this.bloodGroup,
    required this.daysSinceLastDonation,
    required this.pastDonationsCount,
    required this.riskScore,
    required this.riskLevel,
    this.winbackScheduled = false,
  });

  final String donorId;
  final String maskedName;
  final String bloodGroup;
  final int daysSinceLastDonation;
  final int pastDonationsCount;
  final int riskScore;
  final ChurnRiskLevel riskLevel;
  final bool winbackScheduled;

  DonorChurnCandidate copyWith({bool? winbackScheduled}) {
    return DonorChurnCandidate(
      donorId: donorId,
      maskedName: maskedName,
      bloodGroup: bloodGroup,
      daysSinceLastDonation: daysSinceLastDonation,
      pastDonationsCount: pastDonationsCount,
      riskScore: riskScore,
      riskLevel: riskLevel,
      winbackScheduled: winbackScheduled ?? this.winbackScheduled,
    );
  }
}

/// Düzenli bağışçılarda kayıp (churn) riskini tahmin eden ve Sessiz Saatler
/// kuralına uygun geri kazanım penceresi belirleyen AI simülasyon motoru.
class DonorChurnEngine {
  DonorChurnEngine._();

  static DonorChurnCandidate evaluate({
    required String donorId,
    required String rawName,
    required String bloodGroup,
    required int daysSinceLastDonation,
    required int pastDonationsCount,
  }) {
    final daysFactor = ((daysSinceLastDonation - 90).clamp(0, 360) / 3.6);
    final loyaltyWeight = (pastDonationsCount * 4).clamp(0, 20);
    final score = (daysFactor + loyaltyWeight).round().clamp(10, 99);

    final level = daysSinceLastDonation >= 240 || score >= 75
        ? ChurnRiskLevel.high
        : daysSinceLastDonation >= 180 || score >= 50
            ? ChurnRiskLevel.medium
            : ChurnRiskLevel.low;

    return DonorChurnCandidate(
      donorId: donorId,
      maskedName: PrivacyMasker.maskName(rawName),
      bloodGroup: bloodGroup,
      daysSinceLastDonation: daysSinceLastDonation,
      pastDonationsCount: pastDonationsCount,
      riskScore: score,
      riskLevel: level,
    );
  }

  /// Sessiz Saatler (23:00–08:00) kontrolü ile geri kazanım gönderim zamanı döner.
  static String resolveDispatchWindow(DateTime now) {
    final isQuietHours = now.hour >= 23 || now.hour < 8;
    if (isQuietHours) {
      return 'Sessiz Saatler (23:00–08:00) aktif — Bildirim 09:00 için planlandı';
    }
    return 'Uygun saat penceresi — Geri kazanım bildirimi planlandı';
  }
}
