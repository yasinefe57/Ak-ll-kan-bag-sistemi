import 'dart:convert';

import 'offline_card_kv_stub.dart'
    if (dart.library.html) 'offline_card_kv_web.dart'
    if (dart.library.io) 'offline_card_kv_io.dart' as kv;

/// İnternet erişimi olmadan görüntülenebilen Acil Sağlık & Donör Kartı verisi.
class OfflineEmergencyCardData {
  const OfflineEmergencyCardData({
    required this.fullName,
    required this.bloodGroup,
    required this.rareSubgroupLabel,
    required this.allergies,
    required this.chronicConditions,
    required this.regularMedications,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    this.medicalNotes = '',
    required this.updatedAt,
  });

  final String fullName;
  final String bloodGroup;
  final String rareSubgroupLabel;
  final String allergies;
  final List<String> chronicConditions;
  final String regularMedications;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final String medicalNotes;
  final DateTime updatedAt;

  bool get hasEmergencyContact =>
      emergencyContactName.trim().isNotEmpty &&
      emergencyContactPhone.trim().isNotEmpty;

  String get chronicConditionsSummary => chronicConditions.isEmpty
      ? 'Bilinen kronik hastalık yok'
      : chronicConditions.join(', ');

  /// QR kod tarandığında sağlık ekiplerinin doğrudan okuyabileceği
  /// yapılandırılmış özet metin üretir.
  String toQrPayload() {
    final lines = <String>[
      'AKB-ICE-V1',
      'AD:$fullName',
      'KAN:$bloodGroup',
      'NADIR:$rareSubgroupLabel',
      'ALERJI:$allergies',
      'KRONIK:$chronicConditionsSummary',
      'ILAC:$regularMedications',
      'ICE_AD:${emergencyContactName.isEmpty ? "Belirtilmedi" : emergencyContactName}',
      'ICE_TEL:${emergencyContactPhone.isEmpty ? "Belirtilmedi" : emergencyContactPhone}',
    ];
    if (medicalNotes.trim().isNotEmpty) {
      lines.add('NOT:${medicalNotes.trim()}');
    }
    return lines.join('\n');
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'fullName': fullName,
      'bloodGroup': bloodGroup,
      'rareSubgroupLabel': rareSubgroupLabel,
      'allergies': allergies,
      'chronicConditions': chronicConditions,
      'regularMedications': regularMedications,
      'emergencyContactName': emergencyContactName,
      'emergencyContactPhone': emergencyContactPhone,
      'medicalNotes': medicalNotes,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory OfflineEmergencyCardData.fromJson(Map<String, dynamic> json) {
    final rawChronic = json['chronicConditions'];
    final chronicList = rawChronic is List
        ? rawChronic.map((e) => e.toString()).toList()
        : <String>[];

    return OfflineEmergencyCardData(
      fullName: (json['fullName'] ?? 'Kullanıcı').toString(),
      bloodGroup: (json['bloodGroup'] ?? '0-').toString(),
      rareSubgroupLabel: (json['rareSubgroupLabel'] ?? 'Standart').toString(),
      allergies: (json['allergies'] ?? 'Bilinen alerji yok').toString(),
      chronicConditions: chronicList,
      regularMedications:
          (json['regularMedications'] ?? 'Düzenli ilaç kullanımı yok')
              .toString(),
      emergencyContactName: (json['emergencyContactName'] ?? '').toString(),
      emergencyContactPhone: (json['emergencyContactPhone'] ?? '').toString(),
      medicalNotes: (json['medicalNotes'] ?? '').toString(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}

/// Web (`localStorage`) ve Mobil (`dart:io` dosya + bellek) uyumlu
/// çevrimdışı acil sağlık kartı kalıcı kayıt katmanı.
class OfflineEmergencyCardStore {
  OfflineEmergencyCardStore({
    String storageKey = defaultStorageKey,
    bool inMemoryOnly = false,
  })  : _storageKey = storageKey,
        _inMemoryOnly = inMemoryOnly,
        _storage = inMemoryOnly ? null : kv.createPlatformKeyValueStorage();

  static const String defaultStorageKey = 'akb_offline_emergency_card_v1';

  final String _storageKey;
  final bool _inMemoryOnly;
  final kv.PlatformKeyValueStorage? _storage;
  final Map<String, String> _memoryStore = <String, String>{};

  void save(OfflineEmergencyCardData data) {
    final encoded = jsonEncode(data.toJson());
    if (_inMemoryOnly) {
      _memoryStore[_storageKey] = encoded;
    } else {
      _storage?.write(_storageKey, encoded);
    }
  }

  OfflineEmergencyCardData? load() {
    final raw = _inMemoryOnly
        ? _memoryStore[_storageKey]
        : _storage?.read(_storageKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return OfflineEmergencyCardData.fromJson(decoded);
      }
      if (decoded is Map) {
        return OfflineEmergencyCardData.fromJson(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  bool hasSavedCard() => load() != null;

  void clear() {
    if (_inMemoryOnly) {
      _memoryStore.remove(_storageKey);
    } else {
      _storage?.delete(_storageKey);
    }
  }
}
