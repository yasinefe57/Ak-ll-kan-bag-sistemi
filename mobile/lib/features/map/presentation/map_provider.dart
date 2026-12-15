import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/map_models.dart';
import '../data/map_repository.dart';

enum LocationPermissionStatus {
  initial,
  granted,
  denied,
  deniedForever,
  serviceDisabled,
}

class MapState {
  const MapState({
    this.latitude = 41.0082,
    this.longitude = 28.9784,
    this.markers = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = false,
    this.currentPage = 1,
    this.selectedFilter,
    this.permissionStatus = LocationPermissionStatus.initial,
    this.errorMessage,
    this.selectedMarker,
  });

  final double latitude;
  final double longitude;
  final List<MapMarkerItem> markers;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final int currentPage;
  final MapPointType? selectedFilter;
  final LocationPermissionStatus permissionStatus;
  final String? errorMessage;
  final MapMarkerItem? selectedMarker;

  MapState copyWith({
    double? latitude,
    double? longitude,
    List<MapMarkerItem>? markers,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    int? currentPage,
    MapPointType? selectedFilter,
    bool clearFilter = false,
    LocationPermissionStatus? permissionStatus,
    String? errorMessage,
    bool clearError = false,
    MapMarkerItem? selectedMarker,
    bool clearSelectedMarker = false,
  }) {
    return MapState(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      markers: markers ?? this.markers,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      selectedFilter: clearFilter ? null : (selectedFilter ?? this.selectedFilter),
      permissionStatus: permissionStatus ?? this.permissionStatus,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedMarker:
          clearSelectedMarker ? null : (selectedMarker ?? this.selectedMarker),
    );
  }
}

final mapRepositoryProvider = Provider<MapRepository>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return MapRepository(dio: dioClient.dio);
});

final mapProvider = StateNotifierProvider<MapNotifier, MapState>((ref) {
  final repository = ref.watch(mapRepositoryProvider);
  return MapNotifier(repository: repository);
});

class MapNotifier extends StateNotifier<MapState> {
  MapNotifier({required MapRepository repository})
      : _repository = repository,
        super(const MapState());

  final MapRepository _repository;
  static const int _pageSize = 10;

  /// Konum iznini açık rıza ile kontrol eder, GPS koordinatını alır ve harita verisini yükler.
  Future<void> initializeLocationAndLoad() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        state = state.copyWith(
          permissionStatus: LocationPermissionStatus.serviceDisabled,
          errorMessage:
              'Konum servisi kapalı. Yakın merkezleri görmek için konum servisini açabilirsiniz.',
        );
        await loadMarkers(refresh: true);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        state = state.copyWith(
          permissionStatus: LocationPermissionStatus.denied,
          errorMessage:
              'Konum izni verilmedi. Varsayılan bölge üzerinden yakın merkezler gösteriliyor.',
        );
        await loadMarkers(refresh: true);
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        state = state.copyWith(
          permissionStatus: LocationPermissionStatus.deniedForever,
          errorMessage:
              'Konum izni kalıcı olarak reddedildi. Ayarlardan izin verebilirsiniz.',
        );
        await loadMarkers(refresh: true);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );

      state = state.copyWith(
        latitude: position.latitude,
        longitude: position.longitude,
        permissionStatus: LocationPermissionStatus.granted,
      );
      await loadMarkers(refresh: true);
    } catch (_) {
      state = state.copyWith(
        errorMessage:
            'Konum alınamadı, varsayılan merkez koordinatları kullanılıyor.',
      );
      await loadMarkers(refresh: true);
    }
  }

  Future<void> loadMarkers({bool refresh = false}) async {
    final targetPage = refresh ? 1 : state.currentPage;
    if (refresh) {
      state = state.copyWith(isLoading: true, clearError: true);
    } else {
      if (state.isLoadingMore || !state.hasMore) return;
      state = state.copyWith(isLoadingMore: true);
    }

    try {
      final response = await _repository.fetchNearbyMarkers(
        latitude: state.latitude,
        longitude: state.longitude,
        page: targetPage,
        pageSize: _pageSize,
        filterType: state.selectedFilter,
      );

      final updatedMarkers = refresh
          ? response.items
          : [...state.markers, ...response.items];

      state = state.copyWith(
        markers: updatedMarkers,
        isLoading: false,
        isLoadingMore: false,
        hasMore: response.hasMore,
        currentPage: response.page + 1,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        errorMessage: 'Harita verileri yüklenirken bir sorun oluştu.',
      );
    }
  }

  Future<void> setFilter(MapPointType? filter) async {
    if (filter == state.selectedFilter) return;
    state = state.copyWith(
      selectedFilter: filter,
      clearFilter: filter == null,
      clearSelectedMarker: true,
    );
    await loadMarkers(refresh: true);
  }

  void selectMarker(MapMarkerItem? marker) {
    state = state.copyWith(
      selectedMarker: marker,
      clearSelectedMarker: marker == null,
    );
  }
}
