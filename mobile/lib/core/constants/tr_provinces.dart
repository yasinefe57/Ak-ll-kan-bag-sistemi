import 'package:latlong2/latlong.dart';

/// Türkiye'nin 81 ilinin eksiksiz resmi listesi (01 Adana .. 81 Düzce).
const List<String> TR_PROVINCES = <String>[
  'Adana',
  'Adıyaman',
  'Afyonkarahisar',
  'Ağrı',
  'Amasya',
  'Ankara',
  'Antalya',
  'Artvin',
  'Aydın',
  'Balıkesir',
  'Bilecik',
  'Bingöl',
  'Bitlis',
  'Bolu',
  'Burdur',
  'Bursa',
  'Çanakkale',
  'Çankırı',
  'Çorum',
  'Denizli',
  'Diyarbakır',
  'Edirne',
  'Elazığ',
  'Erzincan',
  'Erzurum',
  'Eskişehir',
  'Gaziantep',
  'Giresun',
  'Gümüşhane',
  'Hakkari',
  'Hatay',
  'Isparta',
  'Mersin',
  'İstanbul',
  'İzmir',
  'Kars',
  'Kastamonu',
  'Kayseri',
  'Kırklareli',
  'Kırşehir',
  'Kocaeli',
  'Konya',
  'Kütahya',
  'Malatya',
  'Manisa',
  'Kahramanmaraş',
  'Mardin',
  'Muğla',
  'Muş',
  'Nevşehir',
  'Niğde',
  'Ordu',
  'Rize',
  'Sakarya',
  'Samsun',
  'Siirt',
  'Sinop',
  'Sivas',
  'Tekirdağ',
  'Tokat',
  'Trabzon',
  'Tunceli',
  'Şanlıurfa',
  'Uşak',
  'Van',
  'Yozgat',
  'Zonguldak',
  'Aksaray',
  'Bayburt',
  'Karaman',
  'Kırıkkale',
  'Batman',
  'Şırnak',
  'Bartın',
  'Ardahan',
  'Iğdır',
  'Yalova',
  'Karabük',
  'Kilis',
  'Osmaniye',
  'Düzce',
];

/// Opsiyonel ulusal kapsam seçeneği.
const String kNationalAllProvincesOption = 'Ulusal (81 İl)';

/// Tüm iller filtre seçeneği.
const String kAllProvincesFilterOption = 'Tüm İller (81 İl)';

/// En üstte `Ulusal (81 İl)` seçeneğiyle birlikte 81 il listesi.
const List<String> kTrProvincesWithNational = <String>[
  kNationalAllProvincesOption,
  ...TR_PROVINCES,
];

/// Türkiye'nin tam 7 coğrafi bölgesi.
const List<String> kTurkeySevenRegions = <String>[
  'Marmara',
  'Ege',
  'Akdeniz',
  'İç Anadolu',
  'Karadeniz',
  'Doğu Anadolu',
  'Güneydoğu Anadolu',
];

/// Tek bir il için coğrafi ve simülasyon üst verisi.
class TrProvinceMeta {
  const TrProvinceMeta({
    required this.name,
    required this.plateCode,
    required this.region,
    required this.location,
    required this.phoneAreaCode,
    required this.fillPercent,
    required this.criticalGroups,
    required this.dailyDonations,
    required this.activeHospitals,
    required this.estimatedSmsReach,
  });

  final String name;
  final int plateCode;
  final String region;
  final LatLng location;
  final String phoneAreaCode;
  final int fillPercent;
  final List<String> criticalGroups;
  final int dailyDonations;
  final int activeHospitals;
  final int estimatedSmsReach;
}

/// Türkçe karakter duyarsız arama normalizasyonu.
String normalizeTurkishSearch(String input) {
  return input
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .replaceAll('ı', 'i')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ş', 's')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c')
      .trim();
}

const Map<String, String> _provinceRegions = <String, String>{
  'Adana': 'Akdeniz',
  'Adıyaman': 'Güneydoğu Anadolu',
  'Afyonkarahisar': 'Ege',
  'Ağrı': 'Doğu Anadolu',
  'Amasya': 'Karadeniz',
  'Ankara': 'İç Anadolu',
  'Antalya': 'Akdeniz',
  'Artvin': 'Karadeniz',
  'Aydın': 'Ege',
  'Balıkesir': 'Marmara',
  'Bilecik': 'Marmara',
  'Bingöl': 'Doğu Anadolu',
  'Bitlis': 'Doğu Anadolu',
  'Bolu': 'Karadeniz',
  'Burdur': 'Akdeniz',
  'Bursa': 'Marmara',
  'Çanakkale': 'Marmara',
  'Çankırı': 'İç Anadolu',
  'Çorum': 'Karadeniz',
  'Denizli': 'Ege',
  'Diyarbakır': 'Güneydoğu Anadolu',
  'Edirne': 'Marmara',
  'Elazığ': 'Doğu Anadolu',
  'Erzincan': 'Doğu Anadolu',
  'Erzurum': 'Doğu Anadolu',
  'Eskişehir': 'İç Anadolu',
  'Gaziantep': 'Güneydoğu Anadolu',
  'Giresun': 'Karadeniz',
  'Gümüşhane': 'Karadeniz',
  'Hakkari': 'Doğu Anadolu',
  'Hatay': 'Akdeniz',
  'Isparta': 'Akdeniz',
  'Mersin': 'Akdeniz',
  'İstanbul': 'Marmara',
  'İzmir': 'Ege',
  'Kars': 'Doğu Anadolu',
  'Kastamonu': 'Karadeniz',
  'Kayseri': 'İç Anadolu',
  'Kırklareli': 'Marmara',
  'Kırşehir': 'İç Anadolu',
  'Kocaeli': 'Marmara',
  'Konya': 'İç Anadolu',
  'Kütahya': 'Ege',
  'Malatya': 'Doğu Anadolu',
  'Manisa': 'Ege',
  'Kahramanmaraş': 'Akdeniz',
  'Mardin': 'Güneydoğu Anadolu',
  'Muğla': 'Ege',
  'Muş': 'Doğu Anadolu',
  'Nevşehir': 'İç Anadolu',
  'Niğde': 'İç Anadolu',
  'Ordu': 'Karadeniz',
  'Rize': 'Karadeniz',
  'Sakarya': 'Marmara',
  'Samsun': 'Karadeniz',
  'Siirt': 'Güneydoğu Anadolu',
  'Sinop': 'Karadeniz',
  'Sivas': 'İç Anadolu',
  'Tekirdağ': 'Marmara',
  'Tokat': 'Karadeniz',
  'Trabzon': 'Karadeniz',
  'Tunceli': 'Doğu Anadolu',
  'Şanlıurfa': 'Güneydoğu Anadolu',
  'Uşak': 'Ege',
  'Van': 'Doğu Anadolu',
  'Yozgat': 'İç Anadolu',
  'Zonguldak': 'Karadeniz',
  'Aksaray': 'İç Anadolu',
  'Bayburt': 'Karadeniz',
  'Karaman': 'İç Anadolu',
  'Kırıkkale': 'İç Anadolu',
  'Batman': 'Güneydoğu Anadolu',
  'Şırnak': 'Güneydoğu Anadolu',
  'Bartın': 'Karadeniz',
  'Ardahan': 'Doğu Anadolu',
  'Iğdır': 'Doğu Anadolu',
  'Yalova': 'Marmara',
  'Karabük': 'Karadeniz',
  'Kilis': 'Güneydoğu Anadolu',
  'Osmaniye': 'Akdeniz',
  'Düzce': 'Karadeniz',
};

const Map<String, LatLng> _provinceCoordinates = <String, LatLng>{
  'Adana': LatLng(37.0000, 35.3213),
  'Adıyaman': LatLng(37.7648, 38.2786),
  'Afyonkarahisar': LatLng(38.7507, 30.5567),
  'Ağrı': LatLng(39.7191, 43.0503),
  'Amasya': LatLng(40.6499, 35.8353),
  'Ankara': LatLng(39.9334, 32.8597),
  'Antalya': LatLng(36.8969, 30.7133),
  'Artvin': LatLng(41.1828, 41.8183),
  'Aydın': LatLng(37.8560, 27.8416),
  'Balıkesir': LatLng(39.6484, 27.8826),
  'Bilecik': LatLng(40.1451, 29.9799),
  'Bingöl': LatLng(38.8855, 40.4966),
  'Bitlis': LatLng(38.4006, 42.1095),
  'Bolu': LatLng(40.7350, 31.6061),
  'Burdur': LatLng(37.7203, 30.2908),
  'Bursa': LatLng(40.1885, 29.0610),
  'Çanakkale': LatLng(40.1553, 26.4142),
  'Çankırı': LatLng(40.6013, 33.6134),
  'Çorum': LatLng(40.5506, 34.9556),
  'Denizli': LatLng(37.7765, 29.0864),
  'Diyarbakır': LatLng(37.9144, 40.2306),
  'Edirne': LatLng(41.6771, 26.5557),
  'Elazığ': LatLng(38.6810, 39.2264),
  'Erzincan': LatLng(39.7500, 39.5000),
  'Erzurum': LatLng(39.9043, 41.2679),
  'Eskişehir': LatLng(39.7767, 30.5206),
  'Gaziantep': LatLng(37.0662, 37.3833),
  'Giresun': LatLng(40.9128, 38.3895),
  'Gümüşhane': LatLng(40.4603, 39.4814),
  'Hakkari': LatLng(37.5833, 43.7333),
  'Hatay': LatLng(36.2023, 36.1613),
  'Isparta': LatLng(37.7648, 30.5566),
  'Mersin': LatLng(36.8121, 34.6415),
  'İstanbul': LatLng(41.0082, 28.9784),
  'İzmir': LatLng(38.4237, 27.1428),
  'Kars': LatLng(40.6013, 43.0975),
  'Kastamonu': LatLng(41.3887, 33.7827),
  'Kayseri': LatLng(38.7312, 35.4787),
  'Kırklareli': LatLng(41.7333, 27.2167),
  'Kırşehir': LatLng(39.1425, 34.1709),
  'Kocaeli': LatLng(40.8533, 29.8815),
  'Konya': LatLng(37.8746, 32.4932),
  'Kütahya': LatLng(39.4167, 29.9833),
  'Malatya': LatLng(38.3552, 38.3095),
  'Manisa': LatLng(38.6191, 27.4289),
  'Kahramanmaraş': LatLng(37.5858, 36.9371),
  'Mardin': LatLng(37.3212, 40.7245),
  'Muğla': LatLng(37.2153, 28.3636),
  'Muş': LatLng(38.7432, 41.5064),
  'Nevşehir': LatLng(38.6244, 34.7239),
  'Niğde': LatLng(37.9667, 34.6833),
  'Ordu': LatLng(40.9839, 37.8764),
  'Rize': LatLng(41.0201, 40.5234),
  'Sakarya': LatLng(40.7569, 30.3783),
  'Samsun': LatLng(41.2867, 36.3300),
  'Siirt': LatLng(37.9333, 41.9500),
  'Sinop': LatLng(42.0231, 35.1531),
  'Sivas': LatLng(39.7477, 37.0179),
  'Tekirdağ': LatLng(40.9833, 27.5167),
  'Tokat': LatLng(40.3167, 36.5500),
  'Trabzon': LatLng(41.0027, 39.7168),
  'Tunceli': LatLng(39.1079, 39.5401),
  'Şanlıurfa': LatLng(37.1591, 38.7969),
  'Uşak': LatLng(38.6823, 29.4082),
  'Van': LatLng(38.4891, 43.4089),
  'Yozgat': LatLng(39.8181, 34.8147),
  'Zonguldak': LatLng(41.4564, 31.7987),
  'Aksaray': LatLng(38.3687, 34.0370),
  'Bayburt': LatLng(40.2552, 40.2249),
  'Karaman': LatLng(37.1759, 33.2287),
  'Kırıkkale': LatLng(39.8468, 33.5153),
  'Batman': LatLng(37.8812, 41.1351),
  'Şırnak': LatLng(37.5164, 42.4611),
  'Bartın': LatLng(41.6344, 32.3375),
  'Ardahan': LatLng(41.1105, 42.7022),
  'Iğdır': LatLng(39.9237, 44.0450),
  'Yalova': LatLng(40.6500, 29.2667),
  'Karabük': LatLng(41.2061, 32.6204),
  'Kilis': LatLng(36.7184, 37.1212),
  'Osmaniye': LatLng(37.0742, 36.2478),
  'Düzce': LatLng(40.8438, 31.1565),
};

const Map<String, ({int fill, List<String> critical, int daily, int hospitals, int sms})>
    _featuredProvinceOverrides = {
  'İstanbul': (
    fill: 28,
    critical: ['0-', 'A-', 'B-'],
    daily: 1420,
    hospitals: 68,
    sms: 145000,
  ),
  'Ankara': (
    fill: 46,
    critical: ['0-'],
    daily: 690,
    hospitals: 34,
    sms: 78000,
  ),
  'İzmir': (
    fill: 31,
    critical: ['0-', 'AB-'],
    daily: 510,
    hospitals: 27,
    sms: 64000,
  ),
  'Adana': (
    fill: 34,
    critical: ['A-', 'B-'],
    daily: 285,
    hospitals: 16,
    sms: 38000,
  ),
  'Bursa': (
    fill: 54,
    critical: ['0-'],
    daily: 340,
    hospitals: 19,
    sms: 46000,
  ),
  'Antalya': (
    fill: 62,
    critical: [],
    daily: 310,
    hospitals: 18,
    sms: 41000,
  ),
  'Konya': (
    fill: 71,
    critical: [],
    daily: 265,
    hospitals: 14,
    sms: 36000,
  ),
  'Trabzon': (
    fill: 58,
    critical: ['AB-'],
    daily: 175,
    hospitals: 11,
    sms: 22000,
  ),
  'Gaziantep': (
    fill: 33,
    critical: ['0-', 'A-'],
    daily: 245,
    hospitals: 15,
    sms: 35000,
  ),
  'Diyarbakır': (
    fill: 35,
    critical: ['0-', 'B-'],
    daily: 210,
    hospitals: 13,
    sms: 31000,
  ),
  'Hatay': (
    fill: 30,
    critical: ['0-', 'A-', 'AB-'],
    daily: 195,
    hospitals: 12,
    sms: 29000,
  ),
  'Erzurum': (
    fill: 48,
    critical: ['0-'],
    daily: 148,
    hospitals: 9,
    sms: 19500,
  ),
  'Samsun': (
    fill: 52,
    critical: ['AB-'],
    daily: 190,
    hospitals: 12,
    sms: 26000,
  ),
  'Van': (
    fill: 34,
    critical: ['0-', 'AB-'],
    daily: 132,
    hospitals: 8,
    sms: 21000,
  ),
};

/// 81 ilin tamamı için deterministik stok, hastane ve SMS erişim verisini döndürür.
TrProvinceMeta getProvinceMeta(String provinceName) {
  final idx = TR_PROVINCES.indexOf(provinceName);
  final plate = idx >= 0 ? idx + 1 : 6;
  final name = idx >= 0 ? TR_PROVINCES[idx] : provinceName;
  final region = _provinceRegions[name] ?? 'İç Anadolu';
  final loc = _provinceCoordinates[name] ?? const LatLng(39.9334, 32.8597);
  final areaCode = '0${(212 + (plate * 7) % 270).toString().padLeft(3, '0')}';

  final override = _featuredProvinceOverrides[name];
  if (override != null) {
    return TrProvinceMeta(
      name: name,
      plateCode: plate,
      region: region,
      location: loc,
      phoneAreaCode: areaCode,
      fillPercent: override.fill,
      criticalGroups: override.critical,
      dailyDonations: override.daily,
      activeHospitals: override.hospitals,
      estimatedSmsReach: override.sms,
    );
  }

  // Deterministik, dengeli ve gerçekçi simülasyon değerleri (boş/hata dönmez).
  final hash = (plate * 37 + name.length * 13) % 100;
  final fill = 29 + (hash % 52); // %29 - %80 arası
  final List<String> critical;
  if (fill <= 35) {
    critical = const ['0-', 'AB-'];
  } else if (fill <= 48) {
    critical = const ['0-'];
  } else if (fill <= 58) {
    critical = const ['AB-'];
  } else {
    critical = const [];
  }
  final daily = 45 + (hash * 2);
  final hospitals = 3 + (plate % 9);
  final sms = 6500 + (hash * 240);

  return TrProvinceMeta(
    name: name,
    plateCode: plate,
    region: region,
    location: loc,
    phoneAreaCode: areaCode,
    fillPercent: fill,
    criticalGroups: critical,
    dailyDonations: daily,
    activeHospitals: hospitals,
    estimatedSmsReach: sms,
  );
}

/// 81 ilin tamamının üst veri listesini döndürür.
List<TrProvinceMeta> getAllProvinceMetas() =>
    [for (final p in TR_PROVINCES) getProvinceMeta(p)];

/// Verilen il veya `Ulusal (81 İl)` için tahmini SMS erişim sayısını döndürür.
int estimateSmsReachForProvince(String provinceName, {double urgencyMultiplier = 1.0}) {
  if (provinceName == kNationalAllProvincesOption ||
      provinceName == kAllProvincesFilterOption) {
    return (1850000 * urgencyMultiplier).round();
  }
  final meta = getProvinceMeta(provinceName);
  return (meta.estimatedSmsReach * urgencyMultiplier).round();
}

/// Verilen metinden (hastane alanı / ilçe / adres) il adını çıkarır.
String extractProvinceFromText(String text, {String fallback = 'Ankara'}) {
  final normalized = normalizeTurkishSearch(text);
  for (final province in TR_PROVINCES) {
    if (normalized.contains(normalizeTurkishSearch(province))) {
      return province;
    }
  }
  return fallback;
}

/// İller arası transfer simülasyonu için yakındaki yüksek stoklu destek ilini seçer.
String nearestSupportProvinceFor(String targetProvince) {
  final targetMeta = getProvinceMeta(targetProvince);
  String best = targetProvince == 'Ankara' ? 'Konya' : 'Ankara';
  double bestDist = double.infinity;

  for (final candidate in TR_PROVINCES) {
    if (candidate == targetProvince) continue;
    final meta = getProvinceMeta(candidate);
    if (meta.fillPercent < 50) continue;
    final dLat = meta.location.latitude - targetMeta.location.latitude;
    final dLng = meta.location.longitude - targetMeta.location.longitude;
    final distSq = dLat * dLat + dLng * dLng;
    if (distSq < bestDist) {
      bestDist = distSq;
      best = candidate;
    }
  }
  return best;
}
