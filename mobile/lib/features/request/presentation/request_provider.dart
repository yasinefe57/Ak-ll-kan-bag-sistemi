import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/request_models.dart';
import '../data/request_repository.dart';

class BloodRequestState {
  const BloodRequestState({
    this.currentStep = 0,
    this.selectedBloodType = 'A+',
    this.selectedUrgency = UrgencyLevel.critical,
    this.latitude = 41.0082,
    this.longitude = 28.9784,
    this.locationLabel = 'Mevcut Konum (GPS)',
    this.isLocating = false,
    this.isSubmitting = false,
    this.result,
    this.errorMessage,
  });

  final int currentStep;
  final String selectedBloodType;
  final UrgencyLevel selectedUrgency;
  final double latitude;
  final double longitude;
  final String locationLabel;
  final bool isLocating;
  final bool isSubmitting;
  final BloodRequestResult? result;
  final String? errorMessage;

  BloodRequestState copyWith({
    int? currentStep,
    String? selectedBloodType,
    UrgencyLevel? selectedUrgency,
    double? latitude,
    double? longitude,
    String? locationLabel,
    bool? isLocating,
    bool? isSubmitting,
    BloodRequestResult? result,
    bool clearResult = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BloodRequestState(
      currentStep: currentStep ?? this.currentStep,
      selectedBloodType: selectedBloodType ?? this.selectedBloodType,
      selectedUrgency: selectedUrgency ?? this.selectedUrgency,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationLabel: locationLabel ?? this.locationLabel,
      isLocating: isLocating ?? this.isLocating,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      result: clearResult ? null : (result ?? this.result),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final bloodRequestRepositoryProvider = Provider<BloodRequestRepository>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return BloodRequestRepository(dio: dioClient.dio);
});

final bloodRequestProvider =
    StateNotifierProvider<BloodRequestNotifier, BloodRequestState>((ref) {
  final repository = ref.watch(bloodRequestRepositoryProvider);
  return BloodRequestNotifier(repository: repository);
});

class BloodRequestNotifier extends StateNotifier<BloodRequestState> {
  BloodRequestNotifier({required BloodRequestRepository repository})
      : _repository = repository,
        super(const BloodRequestState());

  final BloodRequestRepository _repository;

  void selectBloodType(String bloodType) {
    state = state.copyWith(selectedBloodType: bloodType, clearError: true);
  }

  void selectUrgency(UrgencyLevel urgency) {
    state = state.copyWith(selectedUrgency: urgency, clearError: true);
  }

  void setManualLocation(double latitude, double longitude) {
    state = state.copyWith(
      latitude: latitude,
      longitude: longitude,
      locationLabel:
          'Haritadan Seçilen Konum (${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)})',
      clearError: true,
    );
  }

  Future<void> useCurrentGpsLocation() async {
    state = state.copyWith(isLocating: true, clearError: true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        state = state.copyWith(
          isLocating: false,
          errorMessage: 'Konum servisi kapalı. Haritadan nokta seçebilirsiniz.',
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        state = state.copyWith(
          isLocating: false,
          errorMessage: 'Konum izni verilmedi. Haritadan nokta seçebilirsiniz.',
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      state = state.copyWith(
        latitude: pos.latitude,
        longitude: pos.longitude,
        locationLabel: 'Doğrulanmış GPS Konumu',
        isLocating: false,
      );
    } catch (_) {
      state = state.copyWith(
        isLocating: false,
        errorMessage: 'GPS konumu alınamadı. Haritadan nokta seçebilirsiniz.',
      );
    }
  }

  void nextStep() {
    if (state.currentStep < 2) {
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

  Future<void> submitRequest() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final result = await _repository.createEmergencyRequest(
        BloodRequestPayload(
          bloodType: state.selectedBloodType,
          urgencyLevel: state.selectedUrgency,
          latitude: state.latitude,
          longitude: state.longitude,
          locationLabel: state.locationLabel,
        ),
      );
      state = state.copyWith(isSubmitting: false, result: result);
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'Acil kan talebi gönderilemedi. Lütfen tekrar deneyin.',
      );
    }
  }

  void reset() {
    state = const BloodRequestState();
  }
}
