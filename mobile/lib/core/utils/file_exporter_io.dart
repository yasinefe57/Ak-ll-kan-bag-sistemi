import 'dart:io';
import 'dart:typed_data';

Future<String> exportPlatformFileImpl({
  required String fileName,
  required Uint8List bytes,
  required String label,
}) async {
  final dir = Directory.systemTemp;
  final file = File('${dir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return '$label kaydedildi (${(bytes.length / 1024).toStringAsFixed(1)} KB): ${file.path}';
}
