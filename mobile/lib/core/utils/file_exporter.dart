import 'dart:typed_data';

import 'file_exporter_stub.dart'
    if (dart.library.io) 'file_exporter_io.dart' as impl;

/// Platforma uygun şekilde PDF, CSV, JSON veya .ics dosyası dışa aktarır.
Future<String> exportPlatformFile({
  required String fileName,
  required Uint8List bytes,
  required String label,
}) {
  return impl.exportPlatformFileImpl(
    fileName: fileName,
    bytes: bytes,
    label: label,
  );
}
