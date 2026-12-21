import 'dart:typed_data';

import 'certificate_exporter_stub.dart'
    if (dart.library.io) 'certificate_exporter_io.dart' as impl;

/// Platforma uygun şekilde PDF sertifikasını dışa aktarır.
Future<String> exportCertificatePdf({
  required String fileName,
  required Uint8List bytes,
}) {
  return impl.exportCertificatePdfImpl(fileName: fileName, bytes: bytes);
}
