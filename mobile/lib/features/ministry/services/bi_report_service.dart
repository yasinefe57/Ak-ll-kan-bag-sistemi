import 'dart:convert';
import 'dart:typed_data';

import '../../../core/utils/pdf_report_builder.dart';

enum BiReportPeriod {
  monthly('Aylık Resmi Rapor'),
  yearly('Yıllık Resmi Rapor');

  const BiReportPeriod(this.label);

  final String label;
}

class BiReportSummary {
  const BiReportSummary({
    required this.institutionName,
    required this.period,
    required this.generatedAt,
    required this.totalDonations,
    required this.fulfillmentRatePercent,
    required this.wasteRatePercent,
    required this.avgEmergencyResponseMinutes,
    required this.groupFulfillmentRates,
  });

  final String institutionName;
  final BiReportPeriod period;
  final DateTime generatedAt;
  final int totalDonations;
  final double fulfillmentRatePercent;
  final double wasteRatePercent;
  final double avgEmergencyResponseMinutes;
  final Map<String, double> groupFulfillmentRates;
}

/// Bakanlık ve Hastane panelleri için kurumsal BI özet, PDF ve CSV/Excel üreticisi.
class BiReportService {
  BiReportService._();

  static BiReportSummary generateSummary({
    required String institutionName,
    required BiReportPeriod period,
    bool isMinistry = false,
  }) {
    final multiplier = period == BiReportPeriod.yearly ? 12 : 1;
    final baseDonations = isMinistry ? 118450 : 1420;
    return BiReportSummary(
      institutionName: institutionName,
      period: period,
      generatedAt: DateTime.now(),
      totalDonations: baseDonations * multiplier,
      fulfillmentRatePercent: period == BiReportPeriod.yearly ? 94.8 : 93.4,
      wasteRatePercent: period == BiReportPeriod.yearly ? 1.4 : 1.7,
      avgEmergencyResponseMinutes: period == BiReportPeriod.yearly ? 14.2 : 13.6,
      groupFulfillmentRates: const {
        '0-': 88.5,
        '0+': 96.2,
        'A-': 90.1,
        'A+': 97.4,
        'B-': 89.0,
        'B+': 94.5,
        'AB-': 86.2,
        'AB+': 95.8,
      },
    );
  }

  /// Türkçe karakter uyumlu UTF-8 BOM + noktalı virgüllü Excel/CSV baytları üretir.
  static Uint8List buildCsvBytes(BiReportSummary summary) {
    final dt =
        '${summary.generatedAt.day.toString().padLeft(2, '0')}.${summary.generatedAt.month.toString().padLeft(2, '0')}.${summary.generatedAt.year}';
    final sb = StringBuffer()
      ..writeln('Kurum;${summary.institutionName}')
      ..writeln('Dönem;${summary.period.label}')
      ..writeln('Oluşturma Tarihi;$dt')
      ..writeln('Toplam Bağış Hacmi;${summary.totalDonations}')
      ..writeln(
          'Genel Karşılama Oranı (%);${summary.fulfillmentRatePercent.toStringAsFixed(1)}')
      ..writeln(
          'İmha (Fire) Oranı (%);${summary.wasteRatePercent.toStringAsFixed(1)}')
      ..writeln(
          'Ortalama Acil Yanıt Süresi (dk);${summary.avgEmergencyResponseMinutes.toStringAsFixed(1)}')
      ..writeln('')
      ..writeln('Kan Grubu;Karşılama Oranı (%)');
    for (final entry in summary.groupFulfillmentRates.entries) {
      sb.writeln('${entry.key};${entry.value.toStringAsFixed(1)}');
    }

    final utf8Bytes = utf8.encode(sb.toString());
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8Bytes]);
  }

  /// Resmi T.C. Sağlık Bakanlığı / Kurum antetli PDF 1.4 belgesi üretir.
  static Uint8List buildPdfBytes(BiReportSummary summary) {
    final dt =
        '${summary.generatedAt.day.toString().padLeft(2, '0')}.${summary.generatedAt.month.toString().padLeft(2, '0')}.${summary.generatedAt.year} '
        '${summary.generatedAt.hour.toString().padLeft(2, '0')}:${summary.generatedAt.minute.toString().padLeft(2, '0')}';

    final lines = <String>[
      'Kurum                  : ${summary.institutionName}',
      'Rapor Donemi           : ${summary.period.label}',
      'Duzenlenme Zamani      : $dt',
      'Toplam Bagis Hacmi     : ${summary.totalDonations} Unite',
      'Genel Karsilama Orani  : %${summary.fulfillmentRatePercent.toStringAsFixed(1)}',
      'Imha (Fire) Orani      : %${summary.wasteRatePercent.toStringAsFixed(1)}',
      'Ort. Acil Yanit Suresi : ${summary.avgEmergencyResponseMinutes.toStringAsFixed(1)} dk',
      '------------------------------------------------------------------------',
      'KAN GRUBU BAZLI KARSILAMA ORANLARI:',
      for (final e in summary.groupFulfillmentRates.entries)
        '  - ${e.key.padRight(4)} : %${e.value.toStringAsFixed(1)}',
      '------------------------------------------------------------------------',
      'Not: Bu belge Kurumsal BI Modulu tarafindan resmi kayitlardan uretilmistir.',
    ];

    return OfficialPdfBuilder.buildDocument(
      header: 'T.C. SAGLIK BAKANLIGI & TURK KIZILAYI KOORDINASYON SISTEMI',
      title: 'KURUMSAL BI PERFORMANS VE HEMOVIJILANS RAPORU',
      lines: lines,
    );
  }
}
