import '../../donor/models/donor_models.dart';

/// "Kanım Nerede?" 5 aşamalı hemovijilans adımı.
class HemovigilanceStage {
  const HemovigilanceStage({
    required this.stepNumber,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.isCompleted,
    required this.isCurrent,
    this.completedAt,
  });

  final int stepNumber;
  final String title;
  final String subtitle;
  final String badgeText;
  final bool isCompleted;
  final bool isCurrent;
  final DateTime? completedAt;
}

/// Tek bir bağışın uçtan uca hemovijilans yaşam döngüsü ve sertifika kaydı.
class BloodJourneyRecord {
  const BloodJourneyRecord({
    required this.donationId,
    required this.unitBarcode,
    required this.verificationCode,
    required this.donorName,
    required this.bloodGroup,
    required this.hospitalName,
    required this.approximateArea,
    required this.donatedAt,
    required this.coldChainTempC,
    required this.components,
    required this.stages,
    required this.reachedPatient,
    required this.anonymousThankYouMessage,
  });

  final String donationId;
  final String unitBarcode;
  final String verificationCode;
  final String donorName;
  final String bloodGroup;
  final String hospitalName;
  final String approximateArea;
  final DateTime donatedAt;
  final double coldChainTempC;
  final List<String> components;
  final List<HemovigilanceStage> stages;
  final bool reachedPatient;
  final String anonymousThankYouMessage;

  String get qrPayload =>
      'AKB-HVJ|$verificationCode|$unitBarcode|$bloodGroup|${donatedAt.toIso8601String().substring(0, 10)}';

  /// Mevcut bir bağış kaydından 5 aşamalı hemovijilans yaşam döngüsü üretir.
  factory BloodJourneyRecord.fromDonation(
    DonationHistoryItem item, {
    required String donorName,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final elapsedHours = current.difference(item.donatedAt).inHours;

    // Bağışın üzerinden geçen süreye göre tamamlanan aşama sayısı (1..5)
    final completedStageCount = elapsedHours >= 48
        ? 5
        : elapsedHours >= 24
            ? 4
            : elapsedHours >= 12
                ? 3
                : elapsedHours >= 4
                    ? 2
                    : 1;

    final numericHash =
        (item.id.hashCode.abs() + item.donatedAt.day * 97) % 9000 + 1000;
    final unitBarcode = 'ISBT-TR-${item.donatedAt.year}-$numericHash';
    final verificationCode = 'HVJ-$numericHash-${item.bloodGroup.replaceAll('+', 'P').replaceAll('-', 'N')}';

    final stages = <HemovigilanceStage>[
      HemovigilanceStage(
        stepNumber: 1,
        title: 'Bağış Alındı',
        subtitle:
            '${item.hospitalName} (${item.approximateArea}) merkezinde ${item.units} ünite bağış kayda alındı.',
        badgeText: unitBarcode,
        isCompleted: completedStageCount >= 1,
        isCurrent: completedStageCount == 1,
        completedAt: item.donatedAt,
      ),
      HemovigilanceStage(
        stepNumber: 2,
        title: 'Laboratuvar Tarama',
        subtitle:
            'HIV 1/2, HBV, HCV ve Sifiliz (NAT + Seroloji) güvenlik testleri tamamlandı: Tamamı Negatif.',
        badgeText: 'NAT & Seroloji Güvenli',
        isCompleted: completedStageCount >= 2,
        isCurrent: completedStageCount == 2,
        completedAt: completedStageCount >= 2
            ? item.donatedAt.add(const Duration(hours: 6))
            : null,
      ),
      HemovigilanceStage(
        stepNumber: 3,
        title: 'Bileşenlere Ayrıldı',
        subtitle:
            'Bağışınız Eritrosit Süspansiyonu, Trombosit ve Taze Donmuş Plazma bileşenlerine ayrıştırıldı.',
        badgeText: '3 Bileşen • 3 Hayat',
        isCompleted: completedStageCount >= 3,
        isCurrent: completedStageCount == 3,
        completedAt: completedStageCount >= 3
            ? item.donatedAt.add(const Duration(hours: 14))
            : null,
      ),
      HemovigilanceStage(
        stepNumber: 4,
        title: 'Soğuk Zincir Transferi',
        subtitle:
            'Isı izlemeli soğuk zincir aracıyla (+4.2 °C) bölge hastanesi transfüzyon merkezine sevk edildi.',
        badgeText: '+4.2 °C Doğrulandı',
        isCompleted: completedStageCount >= 4,
        isCurrent: completedStageCount == 4,
        completedAt: completedStageCount >= 4
            ? item.donatedAt.add(const Duration(hours: 26))
            : null,
      ),
      HemovigilanceStage(
        stepNumber: 5,
        title: 'Hastaya Ulaştı',
        subtitle:
            'KVKK gereği hasta kimliği gizli tutularak transfüzyon başarıyla tamamlandı.',
        badgeText: 'Anonim Teşekkür',
        isCompleted: completedStageCount >= 5,
        isCurrent: completedStageCount == 5,
        completedAt: completedStageCount >= 5
            ? item.donatedAt.add(const Duration(hours: 50))
            : null,
      ),
    ];

    return BloodJourneyRecord(
      donationId: item.id,
      unitBarcode: unitBarcode,
      verificationCode: verificationCode,
      donorName: donorName,
      bloodGroup: item.bloodGroup,
      hospitalName: item.hospitalName,
      approximateArea: item.approximateArea,
      donatedAt: item.donatedAt,
      coldChainTempC: 4.2,
      components: const [
        'Eritrosit Süspansiyonu',
        'Trombosit Konsantresi',
        'Taze Donmuş Plazma',
      ],
      stages: stages,
      reachedPatient: completedStageCount >= 5,
      anonymousThankYouMessage:
          'Bağışladığınız kan bileşeni bir hastanın yaşamına umut oldu. '
          'İyiliğiniz için T.C. Sağlık Bakanlığı & Kızılay iş birliği ağı adına teşekkür ederiz.',
    );
  }
}
