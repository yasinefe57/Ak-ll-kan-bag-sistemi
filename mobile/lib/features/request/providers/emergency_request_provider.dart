import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_client.dart';
import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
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
/// Adım indeksleri: 0 (Kan Grubu & Aciliyet), 1 (Konum, Bölüm & Protokol), 2 (SMS OTP & Onay).
class EmergencyRequestWizardState {
  const EmergencyRequestWizardState({
    this.currentStep = 0,
    this.bloodGroup = '0-',
    this.urgency = RequestUrgency.urgent,
    this.unitsNeeded = 1,
    this.selectedLocation = LocationService.defaultCenter,
    this.hospitalName = 'En Yakın Acil Kan Merkezi',
    this.department = 'Acil Servis (Kırmızı Alan)',
    this.protocolNo = '',
    this.approximateArea = 'İstanbul Merkez Bölgesi',
    this.notes = '',
    this.isGpsVerified = false,
    this.isLocating = false,
    this.isSubmitting = false,
    this.generatedSmsOtp,
    this.enteredSmsOtp = '',
    this.isSmsOtpVerified = false,
    this.errorMessage,
    this.submittedRequest,
  });

  final int currentStep;
  final String bloodGroup;
  final RequestUrgency urgency;
  final int unitsNeeded;
  final LatLng selectedLocation;
  final String hospitalName;
  final String department;
  final String protocolNo;
  final String approximateArea;
  final String notes;
  final bool isGpsVerified;
  final bool isLocating;
  final bool isSubmitting;
  final String? generatedSmsOtp;
  final String enteredSmsOtp;
  final bool isSmsOtpVerified;
  final String? errorMessage;
  final BloodRequestItem? submittedRequest;

  static const int totalSteps = 3;

  bool get canProceedFromStep1 => bloodGroup.isNotEmpty && unitsNeeded >= 1;
  bool get canProceedFromStep2 => hospitalName.trim().length >= 3;
  bool get hasRequiredHospitalFields =>
      hospitalName.trim().length >= 3 &&
      department.trim().isNotEmpty &&
      protocolNo.trim().length >= 6;

  EmergencyRequestWizardState copyWith({
    int? currentStep,
    String? bloodGroup,
    RequestUrgency? urgency,
    int? unitsNeeded,
    LatLng? selectedLocation,
    String? hospitalName,
    String? department,
    String? protocolNo,
    String? approximateArea,
    String? notes,
    bool? isGpsVerified,
    bool? isLocating,
    bool? isSubmitting,
    String? generatedSmsOtp,
    bool clearGeneratedOtp = false,
    String? enteredSmsOtp,
    bool? isSmsOtpVerified,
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
      department: department ?? this.department,
      protocolNo: protocolNo ?? this.protocolNo,
      approximateArea: approximateArea ?? this.approximateArea,
      notes: notes ?? this.notes,
      isGpsVerified: isGpsVerified ?? this.isGpsVerified,
      isLocating: isLocating ?? this.isLocating,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      generatedSmsOtp: clearGeneratedOtp
          ? null
          : (generatedSmsOtp ?? this.generatedSmsOtp),
      enteredSmsOtp: enteredSmsOtp ?? this.enteredSmsOtp,
      isSmsOtpVerified: isSmsOtpVerified ?? this.isSmsOtpVerified,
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
    AuthUser? Function()? getCurrentUser,
    AuditLogNotifier? auditLog,
    bool? enforceSecurityGates,
  })  : _repository = repository,
        _locationService = locationService,
        _onRequestCreated = onRequestCreated,
        _getCurrentUser = getCurrentUser,
        _auditLog = auditLog,
        _enforceSecurityGates =
            enforceSecurityGates ?? (getCurrentUser != null),
        super(const EmergencyRequestWizardState());

  final BloodRequestRepository _repository;
  final LocationService _locationService;
  final void Function(BloodRequestItem created) _onRequestCreated;
  final AuthUser? Function()? _getCurrentUser;
  final AuditLogNotifier? _auditLog;
  final bool _enforceSecurityGates;

  static const String simulatedSmsOtpCode = '482916';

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

  void setDepartment(String department) {
    state = state.copyWith(department: department, clearError: true);
  }

  void setProtocolNo(String protocolNo) {
    state = state.copyWith(protocolNo: protocolNo, clearError: true);
  }

  void setApproximateArea(String area) {
    state = state.copyWith(approximateArea: area, clearError: true);
  }

  void setNotes(String notes) {
    state = state.copyWith(notes: notes, clearError: true);
  }

  /// Adım 3: 6 haneli SMS OTP (simülasyon) kodu üretir.
  String sendSmsOtpSimulation() {
    state = state.copyWith(
      generatedSmsOtp: simulatedSmsOtpCode,
      isSmsOtpVerified: false,
      clearError: true,
    );
    return simulatedSmsOtpCode;
  }

  void setEnteredSmsOtp(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    final trimmed = digits.length > 6 ? digits.substring(0, 6) : digits;
    final matches =
        state.generatedSmsOtp != null && trimmed == state.generatedSmsOtp;
    state = state.copyWith(
      enteredSmsOtp: trimmed,
      isSmsOtpVerified: matches,
      clearError: true,
    );
  }

  bool verifySmsOtpSimulation([String? codeOverride]) {
    final code = (codeOverride ?? state.enteredSmsOtp).trim();
    final expected = state.generatedSmsOtp ?? simulatedSmsOtpCode;
    if (code.length != 6 || code != expected) {
      state = state.copyWith(
        isSmsOtpVerified: false,
        errorMessage:
            '6 haneli SMS doğrulama kodu geçersiz. Simülasyon kodu: $expected',
      );
      return false;
    }

    final user = _getCurrentUser?.call();
    _auditLog?.record(
      action: AuditAction.smsOtpVerified,
      actorName: user?.fullName ?? 'Vatandaş Kullanıcı',
      actorRole: user?.role.apiValue ?? 'donor',
      targetId: PrivacyMasker.maskProtocolNo(state.protocolNo),
      detail: 'Talep onayı için 6 haneli SMS OTP (simülasyon) doğrulandı.',
    );
    state = state.copyWith(
      generatedSmsOtp: expected,
      enteredSmsOtp: code,
      isSmsOtpVerified: true,
      clearError: true,
    );
    return true;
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
    if (state.currentStep == 1) {
      if (!state.canProceedFromStep2) {
        state = state.copyWith(
          errorMessage: 'Lütfen geçerli bir hastane veya kan merkezi adı girin.',
        );
        return;
      }
      if (_enforceSecurityGates) {
        if (state.department.trim().isEmpty) {
          state = state.copyWith(
            errorMessage: 'Lütfen hastane bölümü / servisi seçin.',
          );
          return;
        }
        if (state.protocolNo.trim().length < 6) {
          state = state.copyWith(
            errorMessage:
                'Hasta Protokol/Barkod Numarası zorunludur (en az 6 karakter, ör. PRT-2026-9045).',
          );
          return;
        }
      }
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

  /// Adım 3: Doğrulama kapıları (e-Devlet, SMS OTP, 1 aktif talep, 24s cooldown)
  /// ve acil talebi oluşturma.
  Future<BloodRequestItem?> submitEmergencyRequest({DateTime? now}) async {
    if (!state.canProceedFromStep1 || !state.canProceedFromStep2) {
      state = state.copyWith(
        errorMessage: 'Lütfen kan grubu ve konum bilgilerini eksiksiz doldurun.',
      );
      return null;
    }

    final user = _getCurrentUser?.call();
    final isInstitutional = user?.role.isInstitutional ?? false;

    if (_enforceSecurityGates) {
      if (!state.hasRequiredHospitalFields) {
        state = state.copyWith(
          errorMessage:
              'Hastane Adı, Bölüm ve Hasta Protokol/Barkod Numarası zorunludur.',
        );
        return null;
      }

      if (!isInstitutional && !(user?.isEdevletVerified ?? false)) {
        const msg =
            'Sadece e-Devlet / e-Nabız (simülasyon) ile doğrulanmış hesaplar acil kan talebi açabilir.';
        _auditLog?.record(
          action: AuditAction.requestBlockedAntiSpam,
          actorName: user?.fullName ?? 'Doğrulanmamış Kullanıcı',
          actorRole: user?.role.apiValue ?? 'donor',
          targetId: PrivacyMasker.maskProtocolNo(state.protocolNo),
          detail: 'e-Devlet/e-Nabız doğrulaması eksik olduğu için talep engellendi.',
          timestamp: now,
        );
        state = state.copyWith(errorMessage: msg);
        return null;
      }

      if (!state.isSmsOtpVerified) {
        const msg =
            'Talep onayı için 6 haneli SMS OTP (simülasyon) doğrulaması zorunludur.';
        _auditLog?.record(
          action: AuditAction.requestBlockedAntiSpam,
          actorName: user?.fullName ?? 'Kullanıcı',
          actorRole: user?.role.apiValue ?? 'donor',
          targetId: PrivacyMasker.maskProtocolNo(state.protocolNo),
          detail: '6 haneli SMS OTP doğrulanmadan talep gönderimi engellendi.',
          timestamp: now,
        );
        state = state.copyWith(errorMessage: msg);
        return null;
      }
    }

    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final created = await _repository.createRequest(
        hospitalName: state.hospitalName,
        approximateArea: state.approximateArea,
        department: state.department,
        protocolNo: state.protocolNo,
        requesterId: user?.email,
        requesterNameMasked:
            user != null ? PrivacyMasker.maskName(user.fullName) : null,
        bloodGroup: state.bloodGroup,
        unitsNeeded: state.unitsNeeded,
        urgency: state.urgency,
        latitude: state.selectedLocation.latitude,
        longitude: state.selectedLocation.longitude,
        notes: state.notes,
        isInstitutionalCreator: isInstitutional || !_enforceSecurityGates,
        smsOtpVerified: state.isSmsOtpVerified,
        enforceAntiSpam: _enforceSecurityGates,
        now: now,
      );

      _auditLog?.record(
        action: created.isPendingApproval
            ? AuditAction.requestSubmittedPending
            : AuditAction.requestApprovedInstitutional,
        actorName: user?.fullName ?? 'Kullanıcı',
        actorRole: user?.role.apiValue ?? 'donor',
        targetId: created.id,
        detail: created.isPendingApproval
            ? '${created.bloodGroup} talebi açıldı (${PrivacyMasker.maskProtocolNo(created.protocolNo)}) — Hastane Onayı Bekliyor (Pending).'
            : '${created.bloodGroup} kurumsal talebi doğrudan yayına alındı.',
        timestamp: now,
      );

      _onRequestCreated(created);
      state = state.copyWith(
        isSubmitting: false,
        submittedRequest: created,
      );
      return created;
    } on RequestPolicyException catch (e) {
      _auditLog?.record(
        action: AuditAction.requestBlockedAntiSpam,
        actorName: user?.fullName ?? 'Kullanıcı',
        actorRole: user?.role.apiValue ?? 'donor',
        targetId: PrivacyMasker.maskProtocolNo(state.protocolNo),
        detail: '${e.code}: ${e.message}',
        timestamp: now,
      );
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.message,
      );
      return null;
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
    getCurrentUser: () => ref.read(authProvider).user,
    auditLog: ref.read(auditLogProvider.notifier),
    enforceSecurityGates: true,
    onRequestCreated: (created) {
      // Yalnızca Doğrulanmış Kurumsal Talepler doğrudan canlı harita ve aktif listeye girer.
      if (created.isPubliclyVisible) {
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
      }
      ref.read(requestModerationProvider.notifier).refresh();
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
    if (!item.isPubliclyVisible) return;
    final matchesFilter = state.bloodGroupFilter == null ||
        state.bloodGroupFilter == item.bloodGroup;
    if (matchesFilter) {
      final deduped = state.items.where((e) => e.id != item.id).toList();
      state = state.copyWith(items: [item, ...deduped]);
    }
  }

  void updateOrRemoveItem(BloodRequestItem updated) {
    if (!updated.isPubliclyVisible) {
      state = state.copyWith(
        items: state.items.where((e) => e.id != updated.id).toList(),
      );
      return;
    }
    state = state.copyWith(
      items: [
        for (final item in state.items)
          if (item.id == updated.id) updated else item,
      ],
    );
  }
}

final activeRequestsProvider =
    StateNotifierProvider<ActiveRequestsNotifier, ActiveRequestsState>((ref) {
  return ActiveRequestsNotifier(ref.watch(bloodRequestRepositoryProvider));
});

/// Hastane İki Aşamalı Onay Kuyruğu, TTL Yenileme/Arşivleme ve Şüpheli Bildirim Yönetimi.
class RequestModerationState {
  const RequestModerationState({
    this.pendingRequests = const [],
    this.verifiedRequests = const [],
    this.archivedCount = 0,
    this.hiddenCount = 0,
  });

  final List<BloodRequestItem> pendingRequests;
  final List<BloodRequestItem> verifiedRequests;
  final int archivedCount;
  final int hiddenCount;
}

class RequestModerationNotifier extends StateNotifier<RequestModerationState> {
  RequestModerationNotifier({
    required BloodRequestRepository repository,
    required AuditLogNotifier auditLog,
    required Ref ref,
  })  : _repository = repository,
        _auditLog = auditLog,
        _ref = ref,
        super(const RequestModerationState()) {
    refresh();
  }

  final BloodRequestRepository _repository;
  final AuditLogNotifier _auditLog;
  final Ref _ref;

  void refresh({DateTime? now}) {
    final archived = _repository.archiveExpiredRequests(now: now);
    for (final item in archived) {
      _auditLog.record(
        action: AuditAction.requestAutoArchivedTtl,
        actorName: 'Sistem',
        actorRole: 'system',
        targetId: item.id,
        detail:
            '24 saat içinde hastane tarafından yenilenmediği için otomatik arşivlendi (TTL).',
        timestamp: now,
      );
      _ref.read(activeRequestsProvider.notifier).updateOrRemoveItem(item);
    }

    final snapshot = _repository.getAllRequestsSnapshot();
    state = RequestModerationState(
      pendingRequests:
          snapshot.where((r) => r.isPendingApproval).toList(growable: false),
      verifiedRequests:
          snapshot.where((r) => r.isPubliclyVisible).toList(growable: false),
      archivedCount: snapshot
          .where((r) =>
              r.verificationStatus == RequestVerificationStatus.archivedExpired)
          .length,
      hiddenCount: snapshot
          .where((r) =>
              r.verificationStatus ==
              RequestVerificationStatus.hiddenSuspicious)
          .length,
    );
  }

  /// Hastane/Hekim onayı: Bekleyen talebi "Doğrulanmış Kurumsal Talep" rozetiyle yayına alır.
  BloodRequestItem? approvePendingRequest(String requestId, {DateTime? now}) {
    final actor = _ref.read(authProvider).user;
    final approved = _repository.approvePendingRequest(requestId, now: now);
    if (approved == null) return null;

    _auditLog.record(
      action: AuditAction.requestApprovedInstitutional,
      actorName: actor?.fullName ?? 'Hastane Hekimi',
      actorRole: actor?.role.apiValue ?? 'hospital',
      targetId: approved.id,
      detail:
          '${approved.bloodGroup} talebi (${PrivacyMasker.maskProtocolNo(approved.protocolNo)}) "Doğrulanmış Kurumsal Talep" rozetiyle yayına alındı.',
      timestamp: now,
    );

    _ref.read(activeRequestsProvider.notifier).prependRequest(approved);
    _ref.read(liveMapProvider.notifier).prependEmergencyMarker(
          MapMarkerItem(
            id: approved.id,
            title: 'Doğrulanmış Acil ${approved.bloodGroup} Kan İhtiyacı',
            approximateArea: approved.approximateArea,
            category: MapMarkerCategory.emergencyRequest,
            latitude: approved.latitude,
            longitude: approved.longitude,
            bloodGroup: approved.bloodGroup,
            urgencyLevel: approved.urgency.apiValue,
            unitsNeeded: approved.unitsNeeded,
            distanceKm: 0.0,
          ),
        );
    refresh(now: now);
    return approved;
  }

  /// Hastane/Hekim reddi: Bekleyen talebi reddeder.
  BloodRequestItem? rejectPendingRequest(
    String requestId, {
    String reason = 'Hasta protokol numarası hastane kayıtlarıyla eşleşmedi.',
    DateTime? now,
  }) {
    final actor = _ref.read(authProvider).user;
    final rejected =
        _repository.rejectPendingRequest(requestId, reason: reason);
    if (rejected == null) return null;

    _auditLog.record(
      action: AuditAction.requestRejectedHospital,
      actorName: actor?.fullName ?? 'Hastane Hekimi',
      actorRole: actor?.role.apiValue ?? 'hospital',
      targetId: rejected.id,
      detail: 'Talep reddedildi. Gerekçe: $reason',
      timestamp: now,
    );
    refresh(now: now);
    return rejected;
  }

  /// Hastane 24 saatlik TTL süresini yeniler.
  BloodRequestItem? renewRequestTtl(String requestId, {DateTime? now}) {
    final actor = _ref.read(authProvider).user;
    final renewed = _repository.renewRequestTtl(requestId, now: now);
    if (renewed == null) return null;

    _auditLog.record(
      action: AuditAction.requestRenewedTtl,
      actorName: actor?.fullName ?? 'Hastane Hekimi',
      actorRole: actor?.role.apiValue ?? 'hospital',
      targetId: renewed.id,
      detail: 'Aktif talebin 24 saatlik yayın süresi (TTL) yenilendi.',
      timestamp: now,
    );
    _ref.read(activeRequestsProvider.notifier).updateOrRemoveItem(renewed);
    refresh(now: now);
    return renewed;
  }

  /// Hekim 24 saati beklemeden "İhtiyaç Karşılandı / Yayından Kaldır" dediğinde.
  BloodRequestItem? closeRequestAsFulfilled(String requestId, {DateTime? now}) {
    final actor = _ref.read(authProvider).user;
    final closed = _repository.closeRequestAsFulfilled(requestId);
    if (closed == null) return null;

    _auditLog.record(
      action: AuditAction.requestAutoArchivedTtl,
      actorName: actor?.fullName ?? 'Hastane Hekimi',
      actorRole: actor?.role.apiValue ?? 'hospital',
      targetId: closed.id,
      detail: 'İhtiyaç karşılandı; hekim tarafından yayından kaldırıldı.',
      timestamp: now,
    );
    _ref.read(activeRequestsProvider.notifier).updateOrRemoveItem(closed);
    refresh(now: now);
    return closed;
  }

  /// Donör/Hastane tarafında "Şüpheli Talep Bildir" aksiyonu.
  /// 3 rapora ulaşan talep otomatik gizlenir ve tüm işlemler Audit Log'a yazılır.
  BloodRequestItem reportSuspiciousRequest({
    required String requestId,
    String? reporterIdOverride,
    String? reporterNameOverride,
    String? reporterRoleOverride,
    DateTime? now,
  }) {
    final actor = _ref.read(authProvider).user;
    final reporterId =
        reporterIdOverride ?? actor?.email ?? 'anon-${DateTime.now().microsecondsSinceEpoch}';
    final reporterName = reporterNameOverride ?? actor?.fullName ?? 'Kullanıcı';
    final reporterRole = reporterRoleOverride ?? actor?.role.apiValue ?? 'donor';

    final updated = _repository.reportSuspiciousRequest(
      requestId: requestId,
      reporterId: reporterId,
    );

    _auditLog.record(
      action: AuditAction.requestReportedSuspicious,
      actorName: reporterName,
      actorRole: reporterRole,
      targetId: updated.id,
      detail:
          'Şüpheli talep bildirildi (${updated.reportCount}/${BloodRequestItem.maxSuspiciousReportsBeforeHide}).',
      timestamp: now,
    );

    if (updated.verificationStatus ==
        RequestVerificationStatus.hiddenSuspicious) {
      _auditLog.record(
        action: AuditAction.requestAutoHiddenSpam,
        actorName: 'Sistem',
        actorRole: 'system',
        targetId: updated.id,
        detail:
            '3 şüpheli bildirim eşiğine ulaştığı için talep otomatik olarak gizlendi.',
        timestamp: now,
      );
    }

    _ref.read(activeRequestsProvider.notifier).updateOrRemoveItem(updated);
    refresh(now: now);
    return updated;
  }
}

final requestModerationProvider =
    StateNotifierProvider<RequestModerationNotifier, RequestModerationState>(
        (ref) {
  return RequestModerationNotifier(
    repository: ref.watch(bloodRequestRepositoryProvider),
    auditLog: ref.read(auditLogProvider.notifier),
    ref: ref,
  );
});
