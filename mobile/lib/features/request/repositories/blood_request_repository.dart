import 'dart:math' as math;

import 'package:dio/dio.dart';

import '../../../core/cache/local_cache.dart';
import '../models/blood_request_model.dart';

/// Acil kan taleplerini oluşturan ve sayfalı (paginated) + önbellekli (cached)
/// olarak listeleyen depo.
class BloodRequestRepository {
  BloodRequestRepository({
    required Dio dio,
    LocalCache<PaginatedResult<BloodRequestItem>>? cache,
  })  : _dio = dio,
        _cache = cache ??
            LocalCache<PaginatedResult<BloodRequestItem>>(
              defaultTtl: const Duration(minutes: 2),
            );

  final Dio _dio;
  final LocalCache<PaginatedResult<BloodRequestItem>> _cache;

  final List<BloodRequestItem> _localStore = [
    BloodRequestItem(
      id: 'req-101',
      hospitalName: 'İstanbul Tıp Fakültesi Hastanesi',
      approximateArea: 'Fatih / Çapa Bölgesi',
      bloodGroup: '0-',
      unitsNeeded: 2,
      urgency: RequestUrgency.critical,
      latitude: 41.0186,
      longitude: 28.9344,
      createdAt: DateTime.now().subtract(const Duration(minutes: 14)),
      notes: 'Acil cerrahi müdahale için taze kan ihtiyacı.',
    ),
    BloodRequestItem(
      id: 'req-102',
      hospitalName: 'Göztepe Prof. Dr. Süleyman Yalçın Şehir Hastanesi',
      approximateArea: 'Kadıköy / Göztepe',
      bloodGroup: 'A+',
      unitsNeeded: 1,
      urgency: RequestUrgency.urgent,
      latitude: 40.9857,
      longitude: 29.0575,
      createdAt: DateTime.now().subtract(const Duration(minutes: 42)),
    ),
    BloodRequestItem(
      id: 'req-103',
      hospitalName: 'Başakşehir Çam ve Sakura Şehir Hastanesi',
      approximateArea: 'Başakşehir Yerleşkesi',
      bloodGroup: 'B-',
      unitsNeeded: 3,
      urgency: RequestUrgency.critical,
      latitude: 41.1066,
      longitude: 28.7810,
      createdAt: DateTime.now().subtract(const Duration(hours: 1, minutes: 20)),
    ),
    BloodRequestItem(
      id: 'req-104',
      hospitalName: 'Türk Kızılay Kadıköy Kan Bağışı Merkezi',
      approximateArea: 'Kadıköy Rıhtım Bölgesi',
      bloodGroup: 'AB+',
      unitsNeeded: 1,
      urgency: RequestUrgency.normal,
      latitude: 40.9909,
      longitude: 29.0233,
      createdAt: DateTime.now().subtract(const Duration(hours: 2, minutes: 10)),
    ),
    BloodRequestItem(
      id: 'req-105',
      hospitalName: 'Şişli Hamidiye Etfal Eğitim ve Araştırma Hastanesi',
      approximateArea: 'Şişli / Seyrantepe',
      bloodGroup: '0+',
      unitsNeeded: 2,
      urgency: RequestUrgency.urgent,
      latitude: 41.1032,
      longitude: 28.9875,
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
    ),
  ];

  /// Sayfalı aktif kan taleplerini döndürür.
  Future<PaginatedResult<BloodRequestItem>> fetchRequests({
    int page = 1,
    int pageSize = 4,
    String? bloodGroupFilter,
    bool forceRefresh = false,
  }) async {
    final cacheKey = 'req_${bloodGroupFilter ?? 'all'}_p${page}_s$pageSize';
    if (!forceRefresh) {
      final cached = _cache.get(cacheKey);
      if (cached != null) return cached;
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/requests',
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          'status': 'open',
          if (bloodGroupFilter != null) 'blood_group': bloodGroupFilter,
        },
      );

      final data = response.data;
      if (data != null && data['items'] is List) {
        final items = (data['items'] as List)
            .whereType<Map<String, dynamic>>()
            .map(BloodRequestItem.fromJson)
            .toList();
        final totalCount = (data['total'] as num?)?.toInt() ?? items.length;
        final result = PaginatedResult<BloodRequestItem>(
          items: items,
          page: page,
          pageSize: pageSize,
          totalCount: totalCount,
        );
        _cache.set(cacheKey, result);
        return result;
      }
    } catch (_) {
      // Backend çevrimdışıysa yerel bellek deposundan sayfalı sonuç üretilir.
    }

    final filtered = _localStore
        .where((r) =>
            bloodGroupFilter == null || r.bloodGroup == bloodGroupFilter)
        .toList();

    final start = (page - 1) * pageSize;
    final items = start >= filtered.length
        ? <BloodRequestItem>[]
        : filtered.sublist(start, math.min(start + pageSize, filtered.length));

    final fallback = PaginatedResult<BloodRequestItem>(
      items: items,
      page: page,
      pageSize: pageSize,
      totalCount: filtered.length,
    );
    _cache.set(cacheKey, fallback);
    return fallback;
  }

  /// Yeni acil kan talebi oluşturur ve yerel önbelleği günceller.
  Future<BloodRequestItem> createRequest({
    required String hospitalName,
    required String approximateArea,
    required String bloodGroup,
    required int unitsNeeded,
    required RequestUrgency urgency,
    required double latitude,
    required double longitude,
    String? notes,
  }) async {
    final draft = BloodRequestItem(
      id: 'req-${DateTime.now().millisecondsSinceEpoch}',
      hospitalName: hospitalName.trim(),
      approximateArea: approximateArea.trim(),
      bloodGroup: bloodGroup,
      unitsNeeded: unitsNeeded,
      urgency: urgency,
      latitude: latitude,
      longitude: longitude,
      createdAt: DateTime.now(),
      notes: notes?.trim(),
    );

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/requests',
        data: draft.toCreatePayload(),
      );
      final data = response.data;
      if (data != null && data['id'] != null) {
        final created = BloodRequestItem.fromJson({
          ...data,
          'approximate_area': approximateArea,
        });
        _localStore.insert(0, created);
        _cache.clear();
        return created;
      }
    } catch (_) {
      // Çevrimdışı/demo ortamında yerel listeye kaydedilerek akış tamamlanır.
    }

    _localStore.insert(0, draft);
    _cache.clear();
    return draft;
  }
}
