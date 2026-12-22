import 'dart:convert';
import 'dart:typed_data';

import '../../../core/security/privacy_masker.dart';

/// Dijital Donör Sorgulama Formu çıktısı (QR & PDF uyumlu).
class DigitalDonorFormSubmission {
  const DigitalDonorFormSubmission({
    required this.formId,
    required this.maskedDonorName,
    required this.bloodGroup,
    required this.submittedAt,
    required this.noFeverOrInfection,
    required this.noRecentAntibiotics,
    required this.noRecentSurgeryOrTravel,
    required this.kvkkConsentAccepted,
  });

  final String formId;
  final String maskedDonorName;
  final String bloodGroup;
  final DateTime submittedAt;
  final bool noFeverOrInfection;
  final bool noRecentAntibiotics;
  final bool noRecentSurgeryOrTravel;
  final bool kvkkConsentAccepted;

  bool get isCleared =>
      noFeverOrInfection &&
      noRecentAntibiotics &&
      noRecentSurgeryOrTravel &&
      kvkkConsentAccepted;

  String get qrPayload =>
      'AKB-FORM|$formId|$bloodGroup|${isCleared ? "UYGUN" : "HEKIM_DEGERLENDIRME"}|${submittedAt.toIso8601String().substring(0, 16)}';

  factory DigitalDonorFormSubmission.create({
    required String rawDonorName,
    required String bloodGroup,
    required bool noFeverOrInfection,
    required bool noRecentAntibiotics,
    required bool noRecentSurgeryOrTravel,
    required bool kvkkConsentAccepted,
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    return DigitalDonorFormSubmission(
      formId: 'FRM-${ts.year}-${ts.millisecondsSinceEpoch % 900000 + 100000}',
      maskedDonorName: PrivacyMasker.maskName(rawDonorName),
      bloodGroup: bloodGroup,
      submittedAt: ts,
      noFeverOrInfection: noFeverOrInfection,
      noRecentAntibiotics: noRecentAntibiotics,
      noRecentSurgeryOrTravel: noRecentSurgeryOrTravel,
      kvkkConsentAccepted: kvkkConsentAccepted,
    );
  }
}

/// Dijital Donör Sorgulama Formu için KVKK maskeli PDF 1.4 üreticisi.
class DigitalDonorFormPdfBuilder {
  DigitalDonorFormPdfBuilder._();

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

  static Uint8List buildBytes(DigitalDonorFormSubmission form) {
    final ts =
        '${form.submittedAt.day.toString().padLeft(2, '0')}.${form.submittedAt.month.toString().padLeft(2, '0')}.${form.submittedAt.year} '
        '${form.submittedAt.hour.toString().padLeft(2, '0')}:${form.submittedAt.minute.toString().padLeft(2, '0')}';

    final lines = <String>[
      'T.C. SAGLIK BAKANLIGI & KIZILAY',
      'DIJITAL DONOR SORGULAMA FORMU (KAGITSIZ MERKEZ GIRISI)',
      '------------------------------------------------------------',
      'Form No          : ${form.formId}',
      'Bagisci (KVKK)   : ${form.maskedDonorName}',
      'Kan Grubu        : ${form.bloodGroup}',
      'Zaman Damgasi    : $ts',
      'Durum            : ${form.isCleared ? "ON TARAMA UYGUN" : "HEKIM DEGERLENDIRMESI"}',
      '------------------------------------------------------------',
      '1. Ates / Enfeksiyon Beyani : ${form.noFeverOrInfection ? "Sorun Yok" : "Bildirildi (Maskeli)"}',
      '2. Antibiyotik / Ilac Beyani: ${form.noRecentAntibiotics ? "Sorun Yok" : "Bildirildi (Maskeli)"}',
      '3. Cerrahi / Seyahat Beyani : ${form.noRecentSurgeryOrTravel ? "Sorun Yok" : "Bildirildi (Maskeli)"}',
      'QR Kod Verisi    : ${form.qrPayload}',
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
    for (var i = 1; i < offsets.length; i++) {
      pdf.write('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    pdf.write(
      'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xrefOffset\n%%EOF\n',
    );
    return Uint8List.fromList(utf8.encode(pdf.toString()));
  }
}
