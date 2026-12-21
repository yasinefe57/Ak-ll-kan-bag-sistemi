import 'dart:io';
import 'dart:typed_data';

Future<String> exportCertificatePdfImpl({
  required String fileName,
  required Uint8List bytes,
}) async {
  final dir = Directory.systemTemp;
  final file = File('${dir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return 'PDF sertifika kaydedildi (${(bytes.length / 1024).toStringAsFixed(1)} KB): ${file.path}';
}
