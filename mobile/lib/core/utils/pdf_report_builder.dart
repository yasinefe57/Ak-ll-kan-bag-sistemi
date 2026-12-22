import 'dart:convert';
import 'dart:typed_data';

/// Harici paket gerektirmeyen standart uyumlu çoklu satır PDF 1.4 üreticisi.
/// Kurumsal BI raporları ve KVKK veri taşınabilirliği belgeleri için kullanılır.
class OfficialPdfBuilder {
  OfficialPdfBuilder._();

  static String toPdfAscii(String input) {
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

  /// Başlık, alt başlık ve gövde satırlarından geçerli bir `%PDF-1.4` belgesi üretir.
  static Uint8List buildDocument({
    required String header,
    required String title,
    required List<String> lines,
  }) {
    final stream = StringBuffer()
      ..writeln('BT')
      ..writeln('/F1 13 Tf')
      ..writeln('48 790 Td')
      ..writeln('(${toPdfAscii(header)}) Tj')
      ..writeln('0 -22 Td')
      ..writeln('/F1 16 Tf')
      ..writeln('(${toPdfAscii(title)}) Tj')
      ..writeln('/F1 10 Tf')
      ..writeln('0 -14 Td')
      ..writeln('(------------------------------------------------------------------------) Tj');

    final safeLines = lines.take(40).toList();
    for (final line in safeLines) {
      stream
        ..writeln('0 -16 Td')
        ..writeln('(${toPdfAscii(line)}) Tj');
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
      'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xrefOffset\n%%EOF',
    );
    return Uint8List.fromList(utf8.encode(pdf.toString()));
  }
}
