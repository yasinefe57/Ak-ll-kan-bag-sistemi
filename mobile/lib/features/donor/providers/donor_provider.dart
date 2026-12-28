import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/donor_models.dart';
import '../repositories/donor_repository.dart';

final donorRepositoryProvider = Provider<DonorRepository>((ref) {
  return DonorRepository(dio: ref.watch(dioProvider));
});

class DonorDashboardState {
  const DonorDashboardState({
    this.profile,
    this.history = const [],
    this.badges = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final DonorProfileSummary? profile;
  final List<DonationHistoryItem> history;
  final List<DonorBadge> badges;
  final bool isLoading;
  final String? errorMessage;

  DonorDashboardState copyWith({
    DonorProfileSummary? profile,
    List<DonationHistoryItem>? history,
    List<DonorBadge>? badges,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DonorDashboardState(
      profile: profile ?? this.profile,
      history: history ?? this.history,
      badges: badges ?? this.badges,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class DonorDashboardNotifier extends StateNotifier<DonorDashboardState> {
  DonorDashboardNotifier(this._repository, {this.currentUser})
      : super(const DonorDashboardState());

  final DonorRepository _repository;
  final AuthUser? currentUser;

  Future<void> loadDashboard({bool forceRefresh = false}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final bundle = await _repository.fetchDashboard(
        forceRefresh: forceRefresh,
        fallbackName: currentUser?.fullName,
        fallbackBloodGroup: currentUser?.bloodGroup,
      );
      if (!mounted) return;
      state = state.copyWith(
        profile: bundle.profile,
        history: bundle.history,
        badges: bundle.badges,
        isLoading: false,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Bağışçı paneli verileri yüklenemedi. Lütfen tekrar deneyin.',
      );
    }
  }

  /// Acil bir çağrı kabul edildiğinde bağışçı geçmişini, geri sayımı ve rozetleri
  /// anlık olarak günceller.
  void recordAcceptedEmergencyDonation({
    required String hospitalName,
    required String approximateArea,
    required String bloodGroup,
  }) {
    final current = state.profile;
    if (current == null) return;

    final now = DateTime.now();
    final newItem = DonationHistoryItem(
      id: 'don-${now.millisecondsSinceEpoch}',
      hospitalName: hospitalName,
      approximateArea: approximateArea,
      bloodGroup: bloodGroup,
      donatedAt: now,
      units: 1,
      isEmergencyResponse: true,
      isVerified: false,
    );

    final updatedProfile = current.copyWith(
      totalDonations: current.totalDonations + 1,
      emergencyDonations: current.emergencyDonations + 1,
      lastDonationDate: now,
    );

    _repository.invalidateCache();
    state = state.copyWith(
      profile: updatedProfile,
      history: [newItem, ...state.history],
      badges: updatedProfile.evaluateBadges(),
    );
  }

  /// No-show / QR okutma sonrası güven puanı ve kısıtlama bilgisini profil özetiyle senkronize eder.
  void syncTrustProfile({
    required int trustScore,
    required int noShowCount,
    DateTime? restrictedUntil,
  }) {
    final current = state.profile;
    if (current == null) return;
    state = state.copyWith(
      profile: current.copyWith(
        trustScore: trustScore,
        noShowCount: noShowCount,
        restrictedUntil: restrictedUntil,
        clearRestriction: restrictedUntil == null,
      ),
    );
  }
}

final donorDashboardProvider =
    StateNotifierProvider<DonorDashboardNotifier, DonorDashboardState>((ref) {
  final user = ref.watch(authProvider.select((s) => s.user));
  return DonorDashboardNotifier(
    ref.watch(donorRepositoryProvider),
    currentUser: user,
  );
});
