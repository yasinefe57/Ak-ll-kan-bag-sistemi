import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../models/donation_types.dart';
import '../models/medical_eligibility.dart';

class MedicalEligibilityNotifier extends StateNotifier<MedicalScreeningProfile> {
  MedicalEligibilityNotifier() : super(const MedicalScreeningProfile());

  void updateFromRegistration({
    required int age,
    required double weightKg,
    required bool isFemale,
    required Set<String> chronicConditionIds,
  }) {
    state = MedicalScreeningProfile(
      age: age,
      weightKg: weightKg,
      isFemale: isFemale,
      chronicConditionIds: Set<String>.from(chronicConditionIds),
      temporaryConditionIds: const {},
      isScreened: true,
      screenedAt: DateTime.now(),
    );
  }

  void updatePreDonationScreening({
    required Set<String> chronicConditionIds,
    required Set<String> temporaryConditionIds,
    int? age,
    double? weightKg,
  }) {
    state = state.copyWith(
      age: age ?? state.age,
      weightKg: weightKg ?? state.weightKg,
      chronicConditionIds: Set<String>.from(chronicConditionIds),
      temporaryConditionIds: Set<String>.from(temporaryConditionIds),
      isScreened: true,
      screenedAt: DateTime.now(),
    );
  }

  void updateRareAndTurkok({
    RareBloodSubgroup? rareSubgroup,
    bool? turkokRegistered,
  }) {
    state = state.copyWith(
      rareSubgroup: rareSubgroup ?? state.rareSubgroup,
      turkokRegistered: turkokRegistered ?? state.turkokRegistered,
    );
  }

  void recordDonationType(DonationType type, DateTime donatedAt) {
    final updated = Map<DonationType, DateTime>.from(state.lastDonationByType)
      ..[type] = donatedAt;
    state = state.copyWith(lastDonationByType: updated);
  }

  void reset() {
    state = const MedicalScreeningProfile();
  }
}

final medicalEligibilityProvider =
    StateNotifierProvider<MedicalEligibilityNotifier, MedicalScreeningProfile>(
  (ref) {
    // Oturum değiştiğinde eski kullanıcının tıbbi beyanı sıfırlanır.
    ref.watch(authProvider.select((s) => s.user?.email));
    return MedicalEligibilityNotifier();
  },
);
