/// Uluslararası ICCBBA ISBT 128 Kan Bankacılığı Barkod Üretici ve Doğrulayıcı.
/// - DIN (Donation Identification Number): `G` + 4 haneli merkez + 2 haneli yıl + 6 haneli sıra no
/// - ISO 7064 Mod 37-2 kontrol karakteri
/// - Ürün Kodu (ör. E0311V00 Eritrosit, P0102V00 Trombosit, F0041V00 TDP)
/// - Kan Grubu/Rh kodu ve Julian Son Kullanma Tarihi (`YYJJJ`)
class Isbt128Unit {
  const Isbt128Unit({
    required this.din,
    required this.checkChar,
    required this.productCode,
    required this.productLabel,
    required this.bloodGroup,
    required this.bloodGroupCode,
    required this.collectedAt,
    required this.expiresAt,
  });

  final String din;
  final String checkChar;
  final String productCode;
  final String productLabel;
  final String bloodGroup;
  final String bloodGroupCode;
  final DateTime collectedAt;
  final DateTime expiresAt;

  String get dinWithCheck => '$din$checkChar';

  String get julianExpiry {
    final yy = (expiresAt.year % 100).toString().padLeft(2, '0');
    final startOfYear = DateTime(expiresAt.year, 1, 1);
    final dayOfYear = expiresAt.difference(startOfYear).inDays + 1;
    return '$yy${dayOfYear.toString().padLeft(3, '0')}';
  }

  /// Standart ISBT 128 birleşik barkod dizisi.
  String get fullPayload =>
      '=$din$checkChar | =<$productCode | =%$bloodGroupCode | =&0$julianExpiry';
}

class Isbt128ValidationResult {
  const Isbt128ValidationResult({
    required this.isValid,
    required this.message,
    this.normalizedDin,
    this.detectedBloodGroup,
  });

  final bool isValid;
  final String message;
  final String? normalizedDin;
  final String? detectedBloodGroup;
}

class Isbt128Service {
  Isbt128Service._();

  static const _isoCharset = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ*';

  static const Map<String, String> bloodGroupToCode = {
    '0+': '5100',
    'O+': '5100',
    '0-': '9500',
    'O-': '9500',
    'A+': '6200',
    'A-': '0600',
    'B+': '7300',
    'B-': '1700',
    'AB+': '8400',
    'AB-': '2800',
  };

  static const Map<String, String> codeToBloodGroup = {
    '5100': '0+',
    '9500': '0-',
    '6200': 'A+',
    '0600': 'A-',
    '7300': 'B+',
    '1700': 'B-',
    '8400': 'AB+',
    '2800': 'AB-',
  };

  static const Map<String, String> productLabels = {
    'E0311V00': 'Eritrosit Süspansiyonu',
    'P0102V00': 'Aferez Trombosit',
    'F0041V00': 'Taze Donmuş Plazma (TDP)',
  };

  /// ISO 7064 Mod 37-2 kontrol karakteri hesaplar.
  static String computeCheckChar(String din13) {
    var total = 0;
    for (final ch in din13.toUpperCase().split('')) {
      final idx = _isoCharset.indexOf(ch);
      if (idx < 0) continue;
      total = ((total + idx) * 2) % 37;
    }
    final checkIdx = (38 - total) % 37;
    return _isoCharset[checkIdx];
  }

  /// Deterministik ISBT 128 ünite barkodu üretir.
  static Isbt128Unit generate({
    String centerCode = '9001',
    required DateTime collectedAt,
    required int sequence,
    required String bloodGroup,
    String productCode = 'E0311V00',
    int shelfLifeDays = 42,
  }) {
    final cleanCenter =
        centerCode.replaceAll(RegExp(r'[^0-9A-Z]'), '').padLeft(4, '0').substring(0, 4);
    final yy = (collectedAt.year % 100).toString().padLeft(2, '0');
    final seq = (sequence.abs() % 1000000).toString().padLeft(6, '0');
    final din = 'G$cleanCenter$yy$seq';
    final check = computeCheckChar(din);
    final bgCode = bloodGroupToCode[bloodGroup.toUpperCase()] ?? '9500';
    return Isbt128Unit(
      din: din,
      checkChar: check,
      productCode: productCode,
      productLabel: productLabels[productCode] ?? 'Tam Kan / Bileşen',
      bloodGroup: bloodGroup,
      bloodGroupCode: bgCode,
      collectedAt: collectedAt,
      expiresAt: collectedAt.add(Duration(days: shelfLifeDays)),
    );
  }

  /// Kamera / manuel giriş ile gelen ISBT 128 barkodunu doğrular.
  static Isbt128ValidationResult validate(String rawInput) {
    final trimmed = rawInput.trim().toUpperCase();
    if (trimmed.isEmpty) {
      return const Isbt128ValidationResult(
        isValid: false,
        message: 'ISBT 128 barkod alanı boş bırakılamaz.',
      );
    }

    // Tam payload (`=G900126000101X | ...`) veya sadece DIN (`G900126000101X`)
    final firstPart = trimmed.split('|').first.trim().replaceFirst('=', '');
    if (firstPart.length < 13 || firstPart.length > 14) {
      return const Isbt128ValidationResult(
        isValid: false,
        message:
            'Geçersiz ISBT 128 DIN uzunluğu. Beklenen format: G900126000101 + kontrol karakteri (14 hane).',
      );
    }

    if (!firstPart.startsWith('G') && !firstPart.startsWith('T')) {
      return const Isbt128ValidationResult(
        isValid: false,
        message:
            'ISBT 128 Bağış Kimlik Numarası (DIN) "G" veya "T" ön eki ile başlamalıdır.',
      );
    }

    final din13 = firstPart.substring(0, 13);
    if (!RegExp(r'^[GT][0-9A-Z]{4}[0-9]{8}$').hasMatch(din13)) {
      return const Isbt128ValidationResult(
        isValid: false,
        message: 'DIN formatı standart ISBT 128 yapısıyla (Merkez+Yıl+Sıra) uyuşmuyor.',
      );
    }

    if (firstPart.length == 14) {
      final providedCheck = firstPart[13];
      final expectedCheck = computeCheckChar(din13);
      if (providedCheck != expectedCheck) {
        return Isbt128ValidationResult(
          isValid: false,
          message:
              'ISO 7064 kontrol karakteri hatalı (Girilen: $providedCheck, Beklenen: $expectedCheck).',
        );
      }
    }

    String? detectedBg;
    final bgMatch = RegExp(r'=%([0-9]{4})').firstMatch(trimmed);
    if (bgMatch != null) {
      detectedBg = codeToBloodGroup[bgMatch.group(1)];
    }

    final normalized =
        firstPart.length == 14 ? firstPart : '$din13${computeCheckChar(din13)}';
    return Isbt128ValidationResult(
      isValid: true,
      message:
          'ISBT 128 barkodu doğrulandı (DIN: $normalized${detectedBg != null ? ' • Grup: $detectedBg' : ''}).',
      normalizedDin: normalized,
      detectedBloodGroup: detectedBg,
    );
  }
}
