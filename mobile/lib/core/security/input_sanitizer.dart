/// İstemci tarafı XSS, enjeksiyon, kontrol karakteri ve KVKK PII sızıntı
/// koruması sağlayan merkezi girdi temizleme yardımcısı.
class InputSanitizer {
  const InputSanitizer._();

  static final RegExp _htmlTagRe = RegExp(r'<[^>]*>', multiLine: true);
  static final RegExp _dangerousProtoRe = RegExp(
    r'(javascript:|data:text/html|vbscript:|on\w+\s*=)',
    caseSensitive: false,
  );
  static final RegExp _controlCharsRe = RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]');
  static final RegExp _tcknRe = RegExp(r'\b[1-9]\d{10}\b');
  static final RegExp _trPhoneRe =
      RegExp(r'(?:\+?90\s*|0)?5\d{2}[\s-]?\d{3}[\s-]?\d{2}[\s-]?\d{2}\b');

  /// Serbest metin girdilerini HTML/betik ifadelerinden ve kontrol karakterlerinden arındırır.
  static String sanitizeText(String raw, {int maxLength = 200}) {
    var cleaned = raw
        .replaceAll(_controlCharsRe, '')
        .replaceAll(_htmlTagRe, '')
        .replaceAll(_dangerousProtoRe, '')
        .replaceAll('<', '')
        .replaceAll('>', '')
        .trim();
    if (cleaned.length > maxLength) {
      cleaned = cleaned.substring(0, maxLength);
    }
    return cleaned;
  }

  /// Arama çubuğu girdilerini temizler ve tek boşluğa indirger.
  static String sanitizeSearchQuery(String raw, {int maxLength = 80}) {
    final cleaned = sanitizeText(raw, maxLength: maxLength);
    return cleaned.replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Takas kodu, protokol numarası veya davet kodu için yalnızca güvenli alfanümerik karakterlere izin verir.
  static String sanitizeCode(String raw, {int maxLength = 32}) {
    final upper = raw.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9_-]'), '');
    if (upper.length > maxLength) {
      return upper.substring(0, maxLength);
    }
    return upper;
  }

  /// Log veya denetim metinlerindeki olası T.C. Kimlik ve telefon numaralarını KVKK uyumlu maskeler.
  static String maskSensitiveInText(String text) {
    var masked = text.replaceAllMapped(
      _tcknRe,
      (m) {
        final v = m.group(0)!;
        return '${v.substring(0, 2)}*******${v.substring(9)}';
      },
    );
    masked = masked.replaceAll(_trPhoneRe, '05** *** ** **');
    return masked;
  }
}
