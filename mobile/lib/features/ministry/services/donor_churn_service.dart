import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Bakanlık düzeyinde Bölge ve Kan Grubu Bazlı Toplu Donör Geri Kazanım Kampanyası.
class DonorChurnCampaign {
  const DonorChurnCampaign({
    required this.id,
    required this.region,
    required this.bloodGroup,
    required this.inactiveDaysThreshold,
    required this.targetDonorCount,
    required this.estimatedReturnUnits,
    required this.estimatedReturnPercent,
    required this.sampleDonors,
    this.isDispatched = false,
    this.dispatchedAt,
  });

  final String id;
  final String region;
  final String bloodGroup;
  final int inactiveDaysThreshold;
  final int targetDonorCount;
  final int estimatedReturnUnits;
  final int estimatedReturnPercent;
  final List<DonorChurnCandidate> sampleDonors;
  final bool isDispatched;
  final DateTime? dispatchedAt;

  String get statusLabel => isDispatched ? 'Aktif / Gönderildi' : 'Hazır';

  DonorChurnCampaign copyWith({
    bool? isDispatched,
    DateTime? dispatchedAt,
  }) {
    return DonorChurnCampaign(
      id: id,
      region: region,
      bloodGroup: bloodGroup,
      inactiveDaysThreshold: inactiveDaysThreshold,
      targetDonorCount: targetDonorCount,
      estimatedReturnUnits: estimatedReturnUnits,
      estimatedReturnPercent: estimatedReturnPercent,
      sampleDonors: sampleDonors,
      isDispatched: isDispatched ?? this.isDispatched,
      dispatchedAt: dispatchedAt ?? this.dispatchedAt,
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

  static List<DonorChurnCampaign> buildInitialCampaigns() {
    return [
      DonorChurnCampaign(
        id: 'cmp-marmara-0neg',
        region: 'Marmara Bölgesi',
        bloodGroup: '0-',
        inactiveDaysThreshold: 180,
        targetDonorCount: 1240,
        estimatedReturnUnits: 420,
        estimatedReturnPercent: 34,
        sampleDonors: [
          evaluate(
            donorId: 'dnr-401',
            rawName: 'Ahmet Demir',
            bloodGroup: '0-',
            daysSinceLastDonation: 265,
            pastDonationsCount: 7,
          ),
          evaluate(
            donorId: 'dnr-404',
            rawName: 'Elif Yılmaz',
            bloodGroup: '0-',
            daysSinceLastDonation: 214,
            pastDonationsCount: 5,
          ),
        ],
      ),
      DonorChurnCampaign(
        id: 'cmp-ege-aneg',
        region: 'Ege Bölgesi',
        bloodGroup: 'A-',
        inactiveDaysThreshold: 180,
        targetDonorCount: 860,
        estimatedReturnUnits: 295,
        estimatedReturnPercent: 34,
        sampleDonors: [
          evaluate(
            donorId: 'dnr-402',
            rawName: 'Zeynep Kaya',
            bloodGroup: 'A-',
            daysSinceLastDonation: 195,
            pastDonationsCount: 4,
          ),
          evaluate(
            donorId: 'dnr-405',
            rawName: 'Caner Aydın',
            bloodGroup: 'A-',
            daysSinceLastDonation: 230,
            pastDonationsCount: 6,
          ),
        ],
      ),
      DonorChurnCampaign(
        id: 'cmp-icanadolu-bpos',
        region: 'İç Anadolu Bölgesi',
        bloodGroup: 'B+',
        inactiveDaysThreshold: 180,
        targetDonorCount: 980,
        estimatedReturnUnits: 315,
        estimatedReturnPercent: 32,
        sampleDonors: [
          evaluate(
            donorId: 'dnr-403',
            rawName: 'Murat Şahin',
            bloodGroup: 'B+',
            daysSinceLastDonation: 182,
            pastDonationsCount: 3,
          ),
          evaluate(
            donorId: 'dnr-406',
            rawName: 'Selin Arslan',
            bloodGroup: 'B+',
            daysSinceLastDonation: 205,
            pastDonationsCount: 4,
          ),
        ],
      ),
    ];
  }
}

class DonorChurnCampaignNotifier
    extends StateNotifier<List<DonorChurnCampaign>> {
  DonorChurnCampaignNotifier() : super(DonorChurnEngine.buildInitialCampaigns());

  DonorChurnCampaign? launchCampaign(String campaignId) {
    final target = state.where((c) => c.id == campaignId).firstOrNull;
    if (target == null || target.isDispatched) return null;

    final updated = target.copyWith(
      isDispatched: true,
      dispatchedAt: DateTime.now(),
    );
    state = [
      for (final c in state)
        if (c.id == campaignId) updated else c,
    ];
    return updated;
  }
}

final donorChurnCampaignProvider = StateNotifierProvider<
    DonorChurnCampaignNotifier, List<DonorChurnCampaign>>(
  (ref) => DonorChurnCampaignNotifier(),
);
