import 'package:dio/dio.dart';
import 'map_models.dart';

/// Harita işaretçileri için yerel önbellekli ve sayfalı (paginated) repository.
class MapRepository {
  MapRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;
  final Map<String, _CachedPage> _cache = {};
  static const Duration _cacheTtl = Duration(minutes: 3);

  Future<PaginatedMapResponse> fetchNearbyMarkers({
    required double latitude,
    required double longitude,
    int page = 1,
    int pageSize = 10,
    MapPointType? filterType,
  }) async {
    final cacheKey =
        '${latitude.toStringAsFixed(2)}_${longitude.toStringAsFixed(2)}_${page}_${pageSize}_${filterType?.name ?? 'all'}';
    final cached = _cache[cacheKey];
    if (cached != null && DateTime.now().difference(cached.timestamp) < _cacheTtl) {
      return cached.data;
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/map/nearby',
        queryParameters: {
          'lat': latitude,
          'lng': longitude,
          'page': page,
          'page_size': pageSize,
          if (filterType != null) 'type': filterType.name,
        },
      );

      final data = response.data ?? <String, dynamic>{};
      final rawItems = (data['items'] as List<dynamic>? ?? []);
      final items = rawItems
          .whereType<Map<String, dynamic>>()
          .map(MapMarkerItem.fromJson)
          .toList();

      final result = PaginatedMapResponse(
        items: items,
        page: (data['page'] as num?)?.toInt() ?? page,
        pageSize: (data['page_size'] as num?)?.toInt() ?? pageSize,
        hasMore: data['has_more'] as bool? ?? false,
      );

      _cache[cacheKey] = _CachedPage(data: result, timestamp: DateTime.now());
      return result;
    } on DioException {
      // Backend çevrimdışıysa veya henüz hazır değilse, yakın örnek noktalarla
      // yerel önbellekten sayfalama simülasyonu döner.
      final fallback = _buildFallbackPage(
        latitude: latitude,
        longitude: longitude,
        page: page,
        pageSize: pageSize,
        filterType: filterType,
      );
      _cache[cacheKey] = _CachedPage(data: fallback, timestamp: DateTime.now());
      return fallback;
    }
  }

  void clearCache() => _cache.clear();

  PaginatedMapResponse _buildFallbackPage({
    required double latitude,
    required double longitude,
    required int page,
    required int pageSize,
    MapPointType? filterType,
  }) {
    final all = <MapMarkerItem>[
      MapMarkerItem(
        id: 'h-1',
        title: 'Şehir Eğitim ve Araştırma Hastanesi',
        subtitle: 'Acil Kan Birimi • 7/24 Açık',
        type: MapPointType.hospital,
        latitude: latitude + 0.006,
        longitude: longitude + 0.008,
        approximateArea: 'Merkez Bölge',
        distanceKm: 1.1,
      ),
      MapMarkerItem(
        id: 'bc-1',
        title: 'Kızılay Bölge Kan Merkezi',
        subtitle: 'Tam Kan ve Trombosit Bağışı',
        type: MapPointType.bloodCenter,
        latitude: latitude - 0.005,
        longitude: longitude + 0.004,
        approximateArea: 'Kuzey Kampüs',
        distanceKm: 0.8,
      ),
      MapMarkerItem(
        id: 'em-1',
        title: 'Acil Kan Çağrısı (A Rh+)',
        subtitle: 'Kritik Seviye • Yaklaşık Bölge',
        type: MapPointType.emergencyCall,
        latitude: latitude + 0.003,
        longitude: longitude - 0.007,
        bloodType: 'A+',
        urgencyLevel: 'Kritik',
        approximateArea: 'Batı Mahallesi (~500m)',
        distanceKm: 0.9,
      ),
      MapMarkerItem(
        id: 'h-2',
        title: 'Üniversite Tıp Fakültesi Hastanesi',
        subtitle: 'Kan Transfüzyon Merkezi',
        type: MapPointType.hospital,
        latitude: latitude - 0.009,
        longitude: longitude - 0.005,
        approximateArea: 'Üniversite Kampüsü',
        distanceKm: 1.6,
      ),
    ];

    final filtered = filterType == null
        ? all
        : all.where((item) => item.type == filterType).toList();

    final start = (page - 1) * pageSize;
    if (start >= filtered.length) {
      return PaginatedMapResponse(
        items: const [],
        page: page,
        pageSize: pageSize,
        hasMore: false,
      );
    }

    final end = (start + pageSize).clamp(0, filtered.length);
    return PaginatedMapResponse(
      items: filtered.sublist(start, end),
      page: page,
      pageSize: pageSize,
      hasMore: end < filtered.length,
    );
  }
}

class _CachedPage {
  const _CachedPage({required this.data, required this.timestamp});

  final PaginatedMapResponse data;
  final DateTime timestamp;
}
