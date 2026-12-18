import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_client.dart';
import '../models/map_marker_item.dart';
import '../repositories/map_repository.dart';
import '../services/location_service.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final mapRepositoryProvider = Provider<MapRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return MapRepository(dio: dio);
});

class LiveMapState {
  const LiveMapState({
    this.center = LocationService.defaultCenter,
    this.userLocation,
    this.permissionState = LocationPermissionState.unknown,
    this.hasLocationConsent = false,
    this.markers = const [],
    this.activeFilter,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.currentPage = 1,
    this.hasMore = false,
    this.totalCount = 0,
    this.feedbackMessage,
  });

  final LatLng center;
  final LatLng? userLocation;
  final LocationPermissionState permissionState;
  final bool hasLocationConsent;
  final List<MapMarkerItem> markers;
  final MapMarkerCategory? activeFilter;
  final bool isLoading;
  final bool isLoadingMore;
  final int currentPage;
  final bool hasMore;
  final int totalCount;
  final String? feedbackMessage;

  LiveMapState copyWith({
    LatLng? center,
    LatLng? userLocation,
    LocationPermissionState? permissionState,
    bool? hasLocationConsent,
    List<MapMarkerItem>? markers,
    MapMarkerCategory? activeFilter,
    bool clearFilter = false,
    bool? isLoading,
    bool? isLoadingMore,
    int? currentPage,
    bool? hasMore,
    int? totalCount,
    String? feedbackMessage,
    bool clearFeedback = false,
  }) {
    return LiveMapState(
      center: center ?? this.center,
      userLocation: userLocation ?? this.userLocation,
      permissionState: permissionState ?? this.permissionState,
      hasLocationConsent: hasLocationConsent ?? this.hasLocationConsent,
      markers: markers ?? this.markers,
      activeFilter: clearFilter ? null : (activeFilter ?? this.activeFilter),
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      totalCount: totalCount ?? this.totalCount,
      feedbackMessage:
          clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
    );
  }
}

class LiveMapNotifier extends StateNotifier<LiveMapState> {
  LiveMapNotifier({
    required LocationService locationService,
    required MapRepository repository,
  })  : _locationService = locationService,
        _repository = repository,
        super(const LiveMapState());

  final LocationService _locationService;
  final MapRepository _repository;

  static const int _pageSize = 6;

  /// İlk açılışta izin durumunu kontrol eder ve harita işaretçilerini yükler.
  Future<void> initialize() async {
    state = state.copyWith(isLoading: true, clearFeedback: true);
    final status = await _locationService.checkPermissionStatus();
    if (status == LocationPermissionState.granted) {
      final result = await _locationService.requestAndGetCurrentLocation();
      state = state.copyWith(
        permissionState: result.permissionState,
        hasLocationConsent: true,
        userLocation: result.position,
        center: result.position ?? state.center,
        feedbackMessage: result.message,
      );
    } else {
      state = state.copyWith(permissionState: status);
    }

    await loadMarkers(page: 1, forceRefresh: false);
  }

  /// Kullanıcının açık rızası ile GPS izni ister ve haritayı konuma odaklar.
  Future<void> requestLocationWithConsent() async {
    state = state.copyWith(
      hasLocationConsent: true,
      isLoading: true,
      clearFeedback: true,
    );

    final result = await _locationService.requestAndGetCurrentLocation();
    state = state.copyWith(
      permissionState: result.permissionState,
      userLocation: result.position,
      center: result.position ?? state.center,
      feedbackMessage: result.message,
    );

    await loadMarkers(page: 1, forceRefresh: true);
  }

  /// Kategori filtresini değiştirir (Tümü / Hastane / Kan Merkezi / Acil Çağrı).
  Future<void> setFilter(MapMarkerCategory? filter) async {
    if (state.activeFilter == filter) return;
    state = state.copyWith(
      activeFilter: filter,
      clearFilter: filter == null,
      isLoading: true,
      clearFeedback: true,
    );
    await loadMarkers(page: 1, forceRefresh: false);
  }

  /// İlk sayfayı (veya yenilemeyi) önbellek destekli yükler.
  Future<void> loadMarkers({int page = 1, bool forceRefresh = false}) async {
    if (page == 1) {
      state = state.copyWith(isLoading: true);
    }

    try {
      final result = await _repository.fetchNearbyMarkers(
        center: state.center,
        categoryFilter: state.activeFilter,
        page: page,
        pageSize: _pageSize,
        forceRefresh: forceRefresh,
      );

      state = state.copyWith(
        markers: result.items,
        currentPage: result.page,
        hasMore: result.hasMore,
        totalCount: result.totalCount,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        feedbackMessage:
            'Yakın noktalar yüklenirken bir sorun oluştu. Lütfen tekrar deneyin.',
      );
    }
  }

  /// Sonraki sayfayı yükler (pagination).
  Future<void> loadMoreMarkers() async {
    if (state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);

    try {
      final nextPage = state.currentPage + 1;
      final result = await _repository.fetchNearbyMarkers(
        center: state.center,
        categoryFilter: state.activeFilter,
        page: nextPage,
        pageSize: _pageSize,
      );

      state = state.copyWith(
        markers: [...state.markers, ...result.items],
        currentPage: result.page,
        hasMore: result.hasMore,
        totalCount: result.totalCount,
        isLoadingMore: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLoadingMore: false,
        feedbackMessage: 'Daha fazla kayıt yüklenemedi.',
      );
    }
  }

  /// Yeni acil talep oluşturulduğunda anında haritada gösterir ve önbelleği tazeler.
  void prependEmergencyMarker(MapMarkerItem marker) {
    _repository.invalidateCache();
    final updated = [marker, ...state.markers];
    state = state.copyWith(
      markers: updated,
      totalCount: state.totalCount + 1,
      center: marker.point,
    );
  }

  Future<void> openSettings() async {
    if (state.permissionState == LocationPermissionState.serviceDisabled) {
      await _locationService.openLocationSettings();
    } else {
      await _locationService.openAppSettings();
    }
  }
}

final liveMapProvider =
    StateNotifierProvider<LiveMapNotifier, LiveMapState>((ref) {
  return LiveMapNotifier(
    locationService: ref.watch(locationServiceProvider),
    repository: ref.watch(mapRepositoryProvider),
  );
});
