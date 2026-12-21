import 'dart:convert';
import 'dart:typed_data';

import '../models/hemovigilance_models.dart';

/// Harici paket gerektirmeyen standart uyumlu PDF 1.4 sertifika üreticisi.
class CertificatePdfBuilder {
  CertificatePdfBuilder._();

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

  /// Geçerli bir PDF 1.4 belgesi (`%PDF-1.4 ... %%EOF`) bayt dizisi üretir.
  static Uint8List buildBytes(BloodJourneyRecord record) {
    final dateStr =
        '${record.donatedAt.day.toString().padLeft(2, '0')}.${record.donatedAt.month.toString().padLeft(2, '0')}.${record.donatedAt.year}';

    final lines = <String>[
      'T.C. SAGLIK BAKANLIGI & KIZILAY KOORDINASYON AG I',
      'DIJITAL HAYAT KURTARAN SERTIFIKASI',
      '------------------------------------------------------------',
      'Bagisci Ad Soyad : ${record.donorName}',
      'Kan Grubu        : ${record.bloodGroup}',
      'Bagis Merkezi    : ${record.hospitalName}',
      'Bolge / Tarih    : ${record.approximateArea} - $dateStr',
      'Unite Barkodu    : ${record.unitBarcode}',
      'Dogrulama Kodu   : ${record.verificationCode}',
      'QR Dogrulama     : ${record.qrPayload}',
      '------------------------------------------------------------',
      'HEMOVIJILANS YASAM DONGUSU (5 ASAMA):',
      for (final s in record.stages)
        '${s.stepNumber}. ${s.title} [${s.isCompleted ? "TAMAMLANDI" : "BEKLIYOR"}] - ${s.badgeText}',
      '------------------------------------------------------------',
      'Soguk Zincir     : +${record.coldChainTempC.toStringAsFixed(1)} C Dogrulandi',
      'Bilesenler       : ${record.components.join(", ")}',
      if (record.reachedPatient)
        'Durum            : Hastaya Ulasti (Anonim Tesekkur Kayitli)',
    ];

    final stream = StringBuffer()
      ..writeln('BT')
      ..writeln('/F1 15 Tf')
      ..writeln('50 780 Td')
      ..writeln('(${_toPdfAscii(lines[0])}) Tj')
      ..writeln('0 -24 Td')
      ..writeln('/F1 18 Tf')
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
