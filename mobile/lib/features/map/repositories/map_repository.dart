import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/cache/local_cache.dart';
import '../models/map_marker_item.dart';

/// Yakın hastaneler, kan merkezleri ve aktif acil çağrıları sayfalı (paginated)
/// ve yerel önbellekli (cached) olarak sağlayan depo.
class MapRepository {
  MapRepository({
    required Dio dio,
    LocalCache<PaginatedResult<MapMarkerItem>>? cache,
  })  : _dio = dio,
        _cache = cache ??
            LocalCache<PaginatedResult<MapMarkerItem>>(
              defaultTtl: const Duration(minutes: 3),
            );

  final Dio _dio;
  final LocalCache<PaginatedResult<MapMarkerItem>> _cache;

  /// Sayfalı harita işaretçilerini döndürür.
  /// Önce yerel önbelleği kontrol eder; yoksa hafif API isteği atar.
  Future<PaginatedResult<MapMarkerItem>> fetchNearbyMarkers({
    required LatLng center,
    MapMarkerCategory? categoryFilter,
    int page = 1,
    int pageSize = 6,
    bool forceRefresh = false,
  }) async {
    final cacheKey = _buildCacheKey(center, categoryFilter, page, pageSize);
    if (!forceRefresh) {
      final cached = _cache.get(cacheKey);
      if (cached != null) {
        return cached;
      }
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/map/nearby',
        queryParameters: {
          'lat': center.latitude.toStringAsFixed(3),
          'lng': center.longitude.toStringAsFixed(3),
          'page': page,
          'page_size': pageSize,
          if (categoryFilter != null) 'category': categoryFilter.name,
        },
      );

      final data = response.data;
      if (data != null && data['items'] is List) {
        final items = (data['items'] as List)
            .whereType<Map<String, dynamic>>()
            .map(MapMarkerItem.fromJson)
            .toList();
        final totalCount = (data['total'] as num?)?.toInt() ?? items.length;
        final result = PaginatedResult<MapMarkerItem>(
          items: items,
          page: page,
          pageSize: pageSize,
          totalCount: totalCount,
        );
        _cache.set(cacheKey, result);
        return result;
      }
    } catch (_) {
      // Backend çevrimdışıysa veya erişilemiyorsa yerel örnek veri setinden
      // sayfalı ve mesafe hesaplı yanıt döndürülür.
    }

    final fallback = _buildPaginatedFallback(
      center: center,
      categoryFilter: categoryFilter,
      page: page,
      pageSize: pageSize,
    );
    _cache.set(cacheKey, fallback);
    return fallback;
  }

  /// Yeni bir acil talep oluşturulduğunda yerel önbelleği temizler.
  void invalidateCache() {
    _cache.clear();
  }

  String _buildCacheKey(
    LatLng center,
    MapMarkerCategory? categoryFilter,
    int page,
    int pageSize,
  ) {
    final latKey = center.latitude.toStringAsFixed(2);
    final lngKey = center.longitude.toStringAsFixed(2);
    final catKey = categoryFilter?.name ?? 'all';
    return 'map_${latKey}_${lngKey}_${catKey}_p${page}_s$pageSize';
  }

  PaginatedResult<MapMarkerItem> _buildPaginatedFallback({
    required LatLng center,
    MapMarkerCategory? categoryFilter,
    required int page,
    required int pageSize,
  }) {
    final all = _seedMarkers
        .where((m) => categoryFilter == null || m.category == categoryFilter)
        .map((m) => MapMarkerItem(
              id: m.id,
              title: m.title,
              approximateArea: m.approximateArea,
              category: m.category,
              latitude: m.latitude,
              longitude: m.longitude,
              bloodGroup: m.bloodGroup,
              urgencyLevel: m.urgencyLevel,
              unitsNeeded: m.unitsNeeded,
              distanceKm: _haversineKm(center, m.point),
            ))
        .toList()
      ..sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));

    final start = (page - 1) * pageSize;
    if (start >= all.length) {
      return PaginatedResult<MapMarkerItem>(
        items: const [],
        page: page,
        pageSize: pageSize,
        totalCount: all.length,
      );
    }

    final end = math.min(start + pageSize, all.length);
    return PaginatedResult<MapMarkerItem>(
      items: all.sublist(start, end),
      page: page,
      pageSize: pageSize,
      totalCount: all.length,
    );
  }

  static double _haversineKm(LatLng a, LatLng b) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(b.latitude - a.latitude);
    final dLon = _degToRad(b.longitude - a.longitude);
    final lat1 = _degToRad(a.latitude);
    final lat2 = _degToRad(b.latitude);

    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
    return double.parse((earthRadiusKm * c).toStringAsFixed(1));
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// KVKK uyumlu yerel örnek işaretçiler (yalnızca hastane, kan merkezi ve yaklaşık semt).
  static const List<MapMarkerItem> _seedMarkers = [
    MapMarkerItem(
      id: 'hosp-1',
      title: 'İstanbul Tıp Fakültesi Hastanesi',
      approximateArea: 'Fatih / Çapa Bölgesi',
      category: MapMarkerCategory.hospital,
      latitude: 41.0186,
      longitude: 28.9344,
    ),
    MapMarkerItem(
      id: 'center-1',
      title: 'Türk Kızılay Çapa Kan Bağışı Merkezi',
      approximateArea: 'Fatih Merkez',
      category: MapMarkerCategory.bloodCenter,
      latitude: 41.0165,
      longitude: 28.9380,
    ),
    MapMarkerItem(
      id: 'req-1',
      title: 'Acil 0 Rh- Kan İhtiyacı',
      approximateArea: 'Şişli / Okmeydanı Hastane Bölgesi',
      category: MapMarkerCategory.emergencyRequest,
      latitude: 41.0620,
      longitude: 28.9722,
      bloodGroup: '0-',
      urgencyLevel: 'critical',
      unitsNeeded: 2,
    ),
    MapMarkerItem(
      id: 'hosp-2',
      title: 'Göztepe Prof. Dr. Süleyman Yalçın Şehir Hastanesi',
      approximateArea: 'Kadıköy / Göztepe',
      category: MapMarkerCategory.hospital,
      latitude: 40.9857,
      longitude: 29.0575,
    ),
    MapMarkerItem(
      id: 'center-2',
      title: 'Türk Kızılay Kadıköy Kan Bağışı Merkezi',
      approximateArea: 'Kadıköy Rıhtım Bölgesi',
      category: MapMarkerCategory.bloodCenter,
      latitude: 40.9909,
      longitude: 29.0233,
    ),
    MapMarkerItem(
      id: 'req-2',
      title: 'Acil A Rh+ Kan İhtiyacı',
      approximateArea: 'Üsküdar / Altunizade Hastane Bölgesi',
      category: MapMarkerCategory.emergencyRequest,
      latitude: 41.0225,
      longitude: 29.0440,
      bloodGroup: 'A+',
      urgencyLevel: 'urgent',
      unitsNeeded: 1,
    ),
    MapMarkerItem(
      id: 'hosp-3',
      title: 'Başakşehir Çam ve Sakura Şehir Hastanesi',
      approximateArea: 'Başakşehir Yerleşkesi',
      category: MapMarkerCategory.hospital,
      latitude: 41.1066,
      longitude: 28.7810,
    ),
    MapMarkerItem(
      id: 'req-3',
      title: 'Acil B Rh- Kan İhtiyacı',
      approximateArea: 'Beşiktaş / Fulya Bölgesi',
      category: MapMarkerCategory.emergencyRequest,
      latitude: 41.0558,
      longitude: 29.0005,
      bloodGroup: 'B-',
      urgencyLevel: 'critical',
      unitsNeeded: 3,
    ),
    MapMarkerItem(
      id: 'center-3',
      title: 'Türk Kızılay Bakırköy Kan Merkezi',
      approximateArea: 'Bakırköy Meydan Bölgesi',
      category: MapMarkerCategory.bloodCenter,
      latitude: 40.9802,
      longitude: 28.8726,
    ),
  ];
}
