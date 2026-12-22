import 'dart:convert';
import 'dart:typed_data';

import '../../../core/security/privacy_masker.dart';

enum TransfusionReactionType {
  febrileNonHemolytic('Febril Non-Hemolitik Reaksiyon'),
  allergic('Alerjik / Ürtikeryal Reaksiyon'),
  acuteHemolytic('Akut Hemolitik Reaksiyon (Acil)'),
  trali('TRALI (Transfüzyon İlişkili Akut Akciğer Hasarı)'),
  taco('TACO (Transfüzyon İlişkili Dolaşım Yüklenmesi)');

  const TransfusionReactionType(this.label);
  final String label;
}

enum ReactionSeverity {
  mild('Derece 1 — Hafif'),
  moderate('Derece 2 — Orta'),
  severe('Derece 3 — Ağır'),
  lifeThreatening('Derece 4 — Hayatı Tehdit Eden');

  const ReactionSeverity(this.label);
  final String label;
}

/// T.C. Sağlık Bakanlığı Ulusal Hemovijilans Rehberi uyumlu
/// Transfüzyon İstenmeyen Reaksiyon Bildirim Raporu.
class TransfusionReactionReport {
  const TransfusionReactionReport({
    required this.reportCode,
    required this.hospitalName,
    required this.patientMaskedName,
    required this.protocolNo,
    required this.isbtUnitCode,
    required this.bloodGroup,
    required this.reactionType,
    required this.severity,
    required this.clinicalAction,
    required this.reportedAt,
  });

  final String reportCode;
  final String hospitalName;
  final String patientMaskedName;
  final String protocolNo;
  final String isbtUnitCode;
  final String bloodGroup;
  final TransfusionReactionType reactionType;
  final ReactionSeverity severity;
  final String clinicalAction;
  final DateTime reportedAt;

  static TransfusionReactionReport create({
    required String hospitalName,
    required String patientFullName,
    required String protocolNo,
    required String isbtUnitCode,
    required String bloodGroup,
    required TransfusionReactionType reactionType,
    required ReactionSeverity severity,
    required String clinicalAction,
  }) {
    final now = DateTime.now();
    final suffix = (now.millisecondsSinceEpoch % 900000) + 100000;
    return TransfusionReactionReport(
      reportCode: 'HMV-${now.year}-$suffix',
      hospitalName: hospitalName,
      patientMaskedName: PrivacyMasker.maskName(patientFullName),
      protocolNo: protocolNo.trim(),
      isbtUnitCode: isbtUnitCode.trim().toUpperCase(),
      bloodGroup: bloodGroup,
      reactionType: reactionType,
      severity: severity,
      clinicalAction: clinicalAction.trim(),
      reportedAt: now,
    );
  }
}

/// Harici paket gerektirmeyen Ulusal Hemovijilans Rehberi PDF 1.4 üreticisi.
class HemovigilanceReactionPdfBuilder {
  HemovigilanceReactionPdfBuilder._();

  static String _toPdfAscii(String input) {
    const map = <String, String>{
      'ç': 'c',
      'Ç': 'C',
      'ğ': 'g',
      'Ğ': 'G',
      'ı': 'i',
      'İ': 'I',
      'ö': 'o',
      'Ö': 'O',
      'ş': 's',
      'Ş': 'S',
      'ü': 'u',
      'Ü': 'U',
      '—': '-',
    };
    final sb = StringBuffer();
    for (final ch in input.split('')) {
      final mapped = map[ch] ?? ch;
      if (mapped == '(' || mapped == ')' || mapped == '\\') {
        sb.write('\\$mapped');
      } else if (mapped.codeUnitAt(0) >= 32 && mapped.codeUnitAt(0) <= 126) {
        sb.write(mapped);
      } else {
        sb.write(' ');
      }
    }
    return sb.toString();
  }

  static Uint8List buildBytes(TransfusionReactionReport report) {
    final d = report.reportedAt;
    final dateStr =
        '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

    final lines = <String>[
      'T.C. SAGLIK BAKANLIGI ULUSAL HEMOVIJILANS REHBERI',
      'TRANSFUZYON ISTENMEYEN REAKSIYON BILDIRIM FORMU',
      '------------------------------------------------------------',
      'Bildirim Kodu    : ${report.reportCode}',
      'Bildirim Tarihi  : $dateStr',
      'Kurum / Hastane  : ${report.hospitalName}',
      '------------------------------------------------------------',
      'HASTA & UNITE BILGILERI (KVKK MASKELI):',
      'Hasta (Maskeli)  : ${report.patientMaskedName}',
      'Protokol No      : ${report.protocolNo}',
      'ISBT 128 Unite   : ${report.isbtUnitCode}',
      'Kan Grubu        : ${report.bloodGroup}',
      '------------------------------------------------------------',
      'KLINIK REAKSIYON DETAYI:',
      'Reaksiyon Tipi   : ${report.reactionType.label}',
      'Siddet Derecesi  : ${report.severity.label}',
      'Alinan Aksiyon   : ${report.clinicalAction}',
      '------------------------------------------------------------',
      'Durum            : Ulusal Hemovijilans Agina Kaydedildi',
    ];

    final stream = StringBuffer()
      ..writeln('BT')
      ..writeln('/F1 14 Tf')
      ..writeln('50 780 Td')
      ..writeln('(${_toPdfAscii(lines[0])}) Tj')
      ..writeln('0 -22 Td')
      ..writeln('/F1 15 Tf')
      ..writeln('(${_toPdfAscii(lines[1])}) Tj')
      ..writeln('/F1 11 Tf');

    for (var i = 2; i < lines.length; i++) {
      stream
        ..writeln('0 -18 Td')
        ..writeln('(${_toPdfAscii(lines[i])}) Tj');
    }
    stream.writeln('ET');

    final streamBytes = utf8.encode(stream.toString());
    final objects = <String>[
      '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n',
      '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n',
      '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>\nendobj\n',
      '4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n',
      '5 0 obj\n<< /Length ${streamBytes.length} >>\nstream\n${stream.toString()}endstream\nendobj\n',
    ];

    final pdf = StringBuffer()..write('%PDF-1.4\n');
    final offsets = <int>[0];
    for (final obj in objects) {
      offsets.add(utf8.encode(pdf.toString()).length);
      pdf.write(obj);
    }

    final xrefOffset = utf8.encode(pdf.toString()).length;
    pdf.write('xref\n0 ${objects.length + 1}\n');
    pdf.write('0000000000 65535 f \n');
    for (var i = 1; i <= objects.length; i++) {
      pdf.write('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    pdf.write(
      'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
      'startxref\n$xrefOffset\n%%EOF',
    );
    return Uint8List.fromList(utf8.encode(pdf.toString()));
  }
}
