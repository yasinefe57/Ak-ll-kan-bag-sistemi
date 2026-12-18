import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_client.dart';
import '../../map/models/map_marker_item.dart';
import '../../map/providers/map_provider.dart';
import '../../map/services/location_service.dart';
import '../models/blood_request_model.dart';
import '../repositories/blood_request_repository.dart';

final bloodRequestRepositoryProvider = Provider<BloodRequestRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return BloodRequestRepository(dio: dio);
});

/// 3 Adımda Acil Kan Talebi Sihirbazı Durumu.
/// Adım indeksleri: 0 (Kan Grubu & Aciliyet), 1 (Konum Doğrulama), 2 (Onay).
class EmergencyRequestWizardState {
  const EmergencyRequestWizardState({
    this.currentStep = 0,
    this.bloodGroup = '0-',
    this.urgency = RequestUrgency.urgent,
    this.unitsNeeded = 1,
    this.selectedLocation = LocationService.defaultCenter,
    this.hospitalName = 'En Yakın Acil Kan Merkezi',
    this.approximateArea = 'İstanbul Merkez Bölgesi',
    this.notes = '',
    this.isGpsVerified = false,
    this.isLocating = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.submittedRequest,
  });

  final int currentStep;
  final String bloodGroup;
  final RequestUrgency urgency;
  final int unitsNeeded;
  final LatLng selectedLocation;
  final String hospitalName;
  final String approximateArea;
  final String notes;
  final bool isGpsVerified;
  final bool isLocating;
  final bool isSubmitting;
  final String? errorMessage;
  final BloodRequestItem? submittedRequest;

  static const int totalSteps = 3;

  bool get canProceedFromStep1 => bloodGroup.isNotEmpty && unitsNeeded >= 1;
  bool get canProceedFromStep2 => hospitalName.trim().length >= 3;

  EmergencyRequestWizardState copyWith({
    int? currentStep,
    String? bloodGroup,
    RequestUrgency? urgency,
    int? unitsNeeded,
    LatLng? selectedLocation,
    String? hospitalName,
    String? approximateArea,
    String? notes,
    bool? isGpsVerified,
    bool? isLocating,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    BloodRequestItem? submittedRequest,
    bool clearSubmitted = false,
  }) {
    return EmergencyRequestWizardState(
      currentStep: currentStep ?? this.currentStep,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      urgency: urgency ?? this.urgency,
      unitsNeeded: unitsNeeded ?? this.unitsNeeded,
      selectedLocation: selectedLocation ?? this.selectedLocation,
      hospitalName: hospitalName ?? this.hospitalName,
      approximateArea: approximateArea ?? this.approximateArea,
      notes: notes ?? this.notes,
      isGpsVerified: isGpsVerified ?? this.isGpsVerified,
      isLocating: isLocating ?? this.isLocating,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      submittedRequest: clearSubmitted
          ? null
          : (submittedRequest ?? this.submittedRequest),
    );
  }
}

class EmergencyRequestWizardNotifier
    extends StateNotifier<EmergencyRequestWizardState> {
  EmergencyRequestWizardNotifier({
    required BloodRequestRepository repository,
    required LocationService locationService,
    required void Function(BloodRequestItem created) onRequestCreated,
  })  : _repository = repository,
        _locationService = locationService,
        _onRequestCreated = onRequestCreated,
        super(const EmergencyRequestWizardState());

  final BloodRequestRepository _repository;
  final LocationService _locationService;
  final void Function(BloodRequestItem created) _onRequestCreated;

  void selectBloodGroup(String group) {
    state = state.copyWith(bloodGroup: group, clearError: true);
  }

  void selectUrgency(RequestUrgency urgency) {
    state = state.copyWith(urgency: urgency, clearError: true);
  }

  void setUnitsNeeded(int units) {
    final clamped = units.clamp(1, 10);
    state = state.copyWith(unitsNeeded: clamped, clearError: true);
  }

  void setLocationFromMap(
    LatLng point, {
    String? hospitalName,
    String? approximateArea,
  }) {
    state = state.copyWith(
      selectedLocation: point,
      hospitalName: hospitalName ?? state.hospitalName,
      approximateArea: approximateArea ??
          'Haritadan Seçilen Bölge (${point.latitude.toStringAsFixed(3)}, ${point.longitude.toStringAsFixed(3)})',
      isGpsVerified: false,
      clearError: true,
    );
  }

  void setHospitalName(String name) {
    state = state.copyWith(hospitalName: name, clearError: true);
  }

  void setApproximateArea(String area) {
    state = state.copyWith(approximateArea: area, clearError: true);
  }

  void setNotes(String notes) {
    state = state.copyWith(notes: notes, clearError: true);
  }

  /// Haritadan bir hastaneye tıklanarak sihirbaz açıldığında ön doldurma yapar.
  void applyPresetLocation({
    LatLng? location,
    String? hospitalName,
    String? approximateArea,
  }) {
    state = state.copyWith(
      currentStep: 0,
      selectedLocation: location ?? state.selectedLocation,
      hospitalName: hospitalName ?? state.hospitalName,
      approximateArea: approximateArea ?? state.approximateArea,
      clearError: true,
      clearSubmitted: true,
    );
  }

  /// Adım 2: Otomatik GPS konum doğrulaması.
  Future<void> verifyWithGps() async {
    state = state.copyWith(isLocating: true, clearError: true);
    final result = await _locationService.requestAndGetCurrentLocation();
    if (result.isSuccess && result.position != null) {
      state = state.copyWith(
        selectedLocation: result.position,
        approximateArea:
            'GPS Doğrulandı (${result.position!.latitude.toStringAsFixed(3)}, ${result.position!.longitude.toStringAsFixed(3)})',
        isGpsVerified: true,
        isLocating: false,
      );
    } else {
      state = state.copyWith(
        isLocating: false,
        errorMessage: result.message ??
            'GPS konumu alınamadı. Harita üzerinden dokunarak konum seçebilirsiniz.',
      );
    }
  }

  /// Bir sonraki adıma geçer (maksimum 3 adım: 0 -> 1 -> 2).
  void nextStep() {
    if (state.currentStep == 0 && !state.canProceedFromStep1) {
      state = state.copyWith(
        errorMessage: 'Lütfen kan grubu ve ünite sayısını seçin.',
      );
      return;
    }
    if (state.currentStep == 1 && !state.canProceedFromStep2) {
      state = state.copyWith(
        errorMessage: 'Lütfen geçerli bir hastane veya kan merkezi adı girin.',
      );
      return;
    }
    if (state.currentStep < EmergencyRequestWizardState.totalSteps - 1) {
      state = state.copyWith(
        currentStep: state.currentStep + 1,
        clearError: true,
      );
    }
  }

  void previousStep() {
    if (state.currentStep > 0) {
      state = state.copyWith(
        currentStep: state.currentStep - 1,
        clearError: true,
      );
    }
  }

  /// Adım 3: Onay ve acil çağrıyı başlatma.
  Future<BloodRequestItem?> submitEmergencyRequest() async {
    if (!state.canProceedFromStep1 || !state.canProceedFromStep2) {
      state = state.copyWith(
        errorMessage: 'Lütfen kan grubu ve konum bilgilerini eksiksiz doldurun.',
      );
      return null;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final created = await _repository.createRequest(
        hospitalName: state.hospitalName,
        approximateArea: state.approximateArea,
        bloodGroup: state.bloodGroup,
        unitsNeeded: state.unitsNeeded,
        urgency: state.urgency,
        latitude: state.selectedLocation.latitude,
        longitude: state.selectedLocation.longitude,
        notes: state.notes,
      );

      _onRequestCreated(created);
      state = state.copyWith(
        isSubmitting: false,
        submittedRequest: created,
      );
      return created;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage:
            'Acil kan talebi başlatılırken bir hata oluştu. Lütfen tekrar deneyin.',
      );
      return null;
    }
  }

  void reset() {
    state = const EmergencyRequestWizardState();
  }
}

final emergencyRequestWizardProvider = StateNotifierProvider<
    EmergencyRequestWizardNotifier, EmergencyRequestWizardState>((ref) {
  return EmergencyRequestWizardNotifier(
    repository: ref.watch(bloodRequestRepositoryProvider),
    locationService: ref.watch(locationServiceProvider),
    onRequestCreated: (created) {
      // Canlı harita ve aktif talep listesini anında güncelle.
      ref.read(liveMapProvider.notifier).prependEmergencyMarker(
            MapMarkerItem(
              id: created.id,
              title: 'Acil ${created.bloodGroup} Kan İhtiyacı',
              approximateArea: created.approximateArea,
              category: MapMarkerCategory.emergencyRequest,
              latitude: created.latitude,
              longitude: created.longitude,
              bloodGroup: created.bloodGroup,
              urgencyLevel: created.urgency.apiValue,
              unitsNeeded: created.unitsNeeded,
              distanceKm: 0.0,
            ),
          );
      ref.read(activeRequestsProvider.notifier).prependRequest(created);
    },
  );
});

/// Aktif Acil Talepler Listesi Durumu (Pagination + Local Cache).
class ActiveRequestsState {
  const ActiveRequestsState({
    this.items = const [],
    this.bloodGroupFilter,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.currentPage = 1,
    this.hasMore = false,
    this.errorMessage,
  });

  final List<BloodRequestItem> items;
  final String? bloodGroupFilter;
  final bool isLoading;
  final bool isLoadingMore;
  final int currentPage;
  final bool hasMore;
  final String? errorMessage;

  ActiveRequestsState copyWith({
    List<BloodRequestItem>? items,
    String? bloodGroupFilter,
    bool clearFilter = false,
    bool? isLoading,
    bool? isLoadingMore,
    int? currentPage,
    bool? hasMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ActiveRequestsState(
      items: items ?? this.items,
      bloodGroupFilter:
          clearFilter ? null : (bloodGroupFilter ?? this.bloodGroupFilter),
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ActiveRequestsNotifier extends StateNotifier<ActiveRequestsState> {
  ActiveRequestsNotifier(this._repository) : super(const ActiveRequestsState());

  final BloodRequestRepository _repository;
  static const int _pageSize = 4;

  Future<void> loadInitial({bool forceRefresh = false}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final result = await _repository.fetchRequests(
        page: 1,
        pageSize: _pageSize,
        bloodGroupFilter: state.bloodGroupFilter,
        forceRefresh: forceRefresh,
      );
      state = state.copyWith(
        items: result.items,
        currentPage: result.page,
        hasMore: result.hasMore,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Aktif talepler yüklenemedi. Lütfen tekrar deneyin.',
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final result = await _repository.fetchRequests(
        page: state.currentPage + 1,
        pageSize: _pageSize,
        bloodGroupFilter: state.bloodGroupFilter,
      );
      state = state.copyWith(
        items: [...state.items, ...result.items],
        currentPage: result.page,
        hasMore: result.hasMore,
        isLoadingMore: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: 'Daha fazla talep yüklenemedi.',
      );
    }
  }

  Future<void> setBloodGroupFilter(String? group) async {
    if (state.bloodGroupFilter == group) return;
    state = state.copyWith(
      bloodGroupFilter: group,
      clearFilter: group == null,
    );
    await loadInitial(forceRefresh: false);
  }

  void prependRequest(BloodRequestItem item) {
    final matchesFilter = state.bloodGroupFilter == null ||
        state.bloodGroupFilter == item.bloodGroup;
    if (matchesFilter) {
      state = state.copyWith(items: [item, ...state.items]);
    }
  }
}

final activeRequestsProvider =
    StateNotifierProvider<ActiveRequestsNotifier, ActiveRequestsState>((ref) {
  return ActiveRequestsNotifier(ref.watch(bloodRequestRepositoryProvider));
});
