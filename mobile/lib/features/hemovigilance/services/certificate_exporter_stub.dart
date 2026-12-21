import 'dart:typed_data';

Future<String> exportCertificatePdfImpl({
  required String fileName,
  required Uint8List bytes,
}) async {
  return 'PDF sertifika hazırlandı ($fileName • ${(bytes.length / 1024).toStringAsFixed(1)} KB). Doğrulama kodu panoya kopyalandı.';
}
