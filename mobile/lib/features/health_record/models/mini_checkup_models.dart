import 'package:flutter/foundation.dart';

enum CheckupMetricStatus {
  normal('Normal Aralıkta'),
  borderline('Takip Önerilir'),
  attention('Hekim Kontrolü Önerilir');

  const CheckupMetricStatus(this.label);
  final String label;
}

@immutable
class MiniCheckupMetric {
  const MiniCheckupMetric({
    required this.title,
    required this.valueText,
    required this.referenceRange,
    required this.status,
    required this.summaryNote,
  });

  final String title;
  final String valueText;
  final String referenceRange;
  final CheckupMetricStatus status;
  final String summaryNote;
}

@immutable
class MiniCheckupSummary {
  const MiniCheckupSummary({
    required this.measuredAt,
    required this.metrics,
    required this.serologyCleared,
    required this.overallHeadline,
  });

  final DateTime measuredAt;
  final List<MiniCheckupMetric> metrics;
  final bool serologyCleared;
  final String overallHeadline;

  factory MiniCheckupSummary.fromVitals({
    required double hemoglobinGdL,
    required int systolicMmHg,
    required int diastolicMmHg,
    required int pulseBpm,
    required bool serologyCleared,
    DateTime? measuredAt,
  }) {
    final hbStatus = hemoglobinGdL >= 12.5 && hemoglobinGdL <= 17.5
        ? CheckupMetricStatus.normal
        : CheckupMetricStatus.borderline;
    final bpStatus = systolicMmHg >= 95 &&
            systolicMmHg <= 135 &&
            diastolicMmHg >= 60 &&
            diastolicMmHg <= 88
        ? CheckupMetricStatus.normal
        : CheckupMetricStatus.borderline;
    final pulseStatus = pulseBpm >= 55 && pulseBpm <= 100
        ? CheckupMetricStatus.normal
        : CheckupMetricStatus.borderline;

    final allNormal = hbStatus == CheckupMetricStatus.normal &&
        bpStatus == CheckupMetricStatus.normal &&
        pulseStatus == CheckupMetricStatus.normal &&
        serologyCleared;

    return MiniCheckupSummary(
      measuredAt: measuredAt ?? DateTime.now(),
      serologyCleared: serologyCleared,
      overallHeadline: allNormal
          ? 'Tüm vital bulgularınız ve temel tarama sonuçlarınız ideal aralıktadır.'
          : 'Bazı değerleriniz sınırda; bir sonraki bağış öncesi dinlenme ve beslenmeye dikkat ediniz.',
      metrics: [
        MiniCheckupMetric(
          title: 'Hemoglobin (Hb)',
          valueText: '${hemoglobinGdL.toStringAsFixed(1)} g/dL',
          referenceRange: 'Referans: 12.5 – 17.5 g/dL',
          status: hbStatus,
          summaryNote: hbStatus == CheckupMetricStatus.normal
              ? 'Oksijen taşıma kapasiteniz bağış için uygun.'
              : 'Demir yönünden zengin beslenme önerilir.',
        ),
        MiniCheckupMetric(
          title: 'Tansiyon (KB)',
          valueText: '$systolicMmHg / $diastolicMmHg mmHg',
          referenceRange: 'Referans: 95–135 / 60–88 mmHg',
          status: bpStatus,
          summaryNote: bpStatus == CheckupMetricStatus.normal
              ? 'Kan basıncınız dengeli.'
              : 'Sıvı alımı ve stres kontrolü önerilir.',
        ),
        MiniCheckupMetric(
          title: 'Nabız',
          valueText: '$pulseBpm bpm',
          referenceRange: 'Referans: 55 – 100 bpm',
          status: pulseStatus,
          summaryNote: pulseStatus == CheckupMetricStatus.normal
              ? 'Kalp ritminiz düzenli aralıkta.'
              : 'Nabzınız dinlenme sonrası tekrar değerlendirilmeli.',
        ),
      ],
    );
  }
}
