import 'dart:typed_data';

Future<String> exportPlatformFileImpl({
  required String fileName,
  required Uint8List bytes,
  required String label,
}) async {
  return '$label hazırlandı ($fileName • ${(bytes.length / 1024).toStringAsFixed(1)} KB).';
}
