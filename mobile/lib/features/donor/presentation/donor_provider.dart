import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/donor_models.dart';

class DonorState {
  final bool isLoading;
  final String? errorMessage;
  final DonorProfile? profile;
  final List<DonationHistoryItem> history;
  final List<DonorBadge> badges;

  const DonorState({
    this.isLoading = false,
    this.errorMessage,
    this.profile,
    this.history = const [],
    this.badges = const [],
  });

  DonorState copyWith({
    bool? isLoading,
    String? errorMessage,
    DonorProfile? profile,
    List<DonationHistoryItem>? history,
    List<DonorBadge>? badges,
  }) {
    return DonorState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      profile: profile ?? this.profile,
      history: history ?? this.history,
      badges: badges ?? this.badges,
    );
  }
}

class DonorNotifier extends StateNotifier<DonorState> {
  DonorNotifier() : super(const DonorState()) {
    loadDashboard();
  }

  Future<void> loadDashboard({bool forceRefresh = false}) async {
    if (!forceRefresh && state.profile != null) {
      return; // Önbellekten hızlı sunum
    }

    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 350));

      final lastDonation = DateTime.now().subtract(const Duration(days: 62));
      final profile = DonorProfile(
        fullName: 'Gönüllü Bağışçı',
        bloodGroup: 'A+',
        totalDonations: 4,
        lastDonationDate: lastDonation,
        waitingPeriodDays: 90,
      );

      final history = [
        DonationHistoryItem(
          id: 'don-1',
          hospitalName: 'Ankara Şehir Hastanesi',
          bloodGroup: 'A+',
          donatedAt: lastDonation,
        ),
        DonationHistoryItem(
          id: 'don-2',
          hospitalName: 'Hacettepe Üniversitesi Hastanesi',
          bloodGroup: 'A+',
          donatedAt: DateTime.now().subtract(const Duration(days: 165)),
        ),
      ];

      final badges = _buildBadges(profile.totalDonations, emergencyCount: 1);

      state = state.copyWith(
        isLoading: false,
        profile: profile,
        history: history,
        badges: badges,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Bağışçı bilgileri yüklenirken bir sorun oluştu.',
      );
    }
  }

  List<DonorBadge> _buildBadges(int totalDonations, {required int emergencyCount}) {
    return [
      DonorBadge(
        id: 'first_donation',
        title: 'İlk Bağış',
        description: 'İlk kan bağışını başarıyla tamamladın.',
        iconKey: 'favorite',
        isEarned: totalDonations >= 1,
        earnedAt: totalDonations >= 1 ? DateTime.now() : null,
        currentProgress: totalDonations.clamp(0, 1),
        targetProgress: 1,
      ),
      DonorBadge(
        id: 'regular_donor',
        title: 'Düzenli Bağışçı',
        description: '3 veya daha fazla kan bağışı gerçekleştirdin.',
        iconKey: 'verified',
        isEarned: totalDonations >= 3,
        earnedAt: totalDonations >= 3 ? DateTime.now() : null,
        currentProgress: totalDonations.clamp(0, 3),
        targetProgress: 3,
      ),
      DonorBadge(
        id: 'emergency_hero',
        title: 'Acil Kahraman',
        description: 'Acil kan çağrısına yanıt verip hayat kurtardın.',
        iconKey: 'bolt',
        isEarned: emergencyCount >= 1,
        earnedAt: emergencyCount >= 1 ? DateTime.now() : null,
        currentProgress: emergencyCount.clamp(0, 1),
        targetProgress: 1,
      ),
      DonorBadge(
        id: 'life_saver',
        title: 'Yaşam Kurtarıcı',
        description: '5 kez kan bağışlayarak topluma örnek oldun.',
        iconKey: 'workspace_premium',
        isEarned: totalDonations >= 5,
        earnedAt: totalDonations >= 5 ? DateTime.now() : null,
        currentProgress: totalDonations.clamp(0, 5),
        targetProgress: 5,
      ),
    ];
  }
}

final donorProvider = StateNotifierProvider<DonorNotifier, DonorState>((ref) {
  return DonorNotifier();
});
