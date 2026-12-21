/// KVKK veri minimizasyonu kapsamında kişisel ve klinik verileri maskeleyen
/// merkezi güvenlik yardımcısı.
class PrivacyMasker {
  const PrivacyMasker._();

  /// Ad Soyad maskeleme: "Ahmet Yılmaz" -> "A*** Y***"
  static String maskName(String rawName) {
    final parts = rawName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '***';
    return parts.map((word) => '${word[0].toUpperCase()}***').join(' ');
  }

  /// Telefon maskeleme: "0532 123 45 67" -> "05** *** ** 67"
  static String maskPhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return '****';
    final prefix = digits.length >= 2 ? digits.substring(0, 2) : digits[0];
    final suffix = digits.substring(digits.length - 2);
    return '$prefix** *** ** $suffix';
  }

  /// Protokol numarası maskeleme: "PRT-2026-8412" -> "PRT-****-8412"
  static String maskProtocolNo(String rawProtocol) {
    final trimmed = rawProtocol.trim().toUpperCase();
    if (trimmed.isEmpty) return '****';
    final segments = trimmed.split('-');
    if (segments.length >= 3) {
      return '${segments.first}-****-${segments.last}';
    }
    if (trimmed.length <= 4) {
      return '****';
    }
    return '${trimmed.substring(0, 2)}****${trimmed.substring(trimmed.length - 2)}';
  }

  /// E-posta maskeleme: "ahmet.yilmaz@example.com" -> "a***@example.com"
  static String maskEmail(String rawEmail) {
    final trimmed = rawEmail.trim();
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 0 || atIndex == trimmed.length - 1) {
      return '***';
    }
    final local = trimmed.substring(0, atIndex);
    final domain = trimmed.substring(atIndex + 1);
    final first = local[0];
    return '$first***@$domain';
  }

  /// T.C. Kimlik Numarası maskeleme: "10000000146" -> "10*******46"
  static String maskTckn(String rawTckn) {
    final digits = rawTckn.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 11) return '***********';
    return '${digits.substring(0, 2)}*******${digits.substring(9)}';
  }

  /// Standart 11 haneli T.C. Kimlik Numarası format ve kontrol basamağı doğrulaması.
  static bool isValidTurkishId(String raw) {
    final digits = raw.trim();
    if (!RegExp(r'^\d{11}$').hasMatch(digits)) return false;
    if (digits.startsWith('0')) return false;

    final d = digits.split('').map(int.parse).toList();
    final oddSum = d[0] + d[2] + d[4] + d[6] + d[8];
    final evenSum = d[1] + d[3] + d[5] + d[7];
    final digit10 = ((oddSum * 7) - evenSum) % 10;
    final normalizedDigit10 = digit10 < 0 ? digit10 + 10 : digit10;
    if (d[9] != normalizedDigit10) return false;

    final first10Sum = d.sublist(0, 10).reduce((a, b) => a + b);
    return d[10] == first10Sum % 10;
  }
}
