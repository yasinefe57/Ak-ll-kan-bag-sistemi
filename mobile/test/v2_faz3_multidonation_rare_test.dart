import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/features/eligibility/models/donation_types.dart';
import 'package:akilli_kan_bagisi/features/eligibility/models/medical_eligibility.dart';
import 'package:akilli_kan_bagisi/features/eligibility/providers/eligibility_provider.dart';

void main() {
  group('Faz V2-3 — Çok Yönlü Bağış Türleri ve Nadir Kan Alt Grupları', () {
    test('Tam Kan, Aferez ve Plazma için ayrı bekleme süreleri doğru hesaplanır',
        () {
      final now = DateTime(2026, 12, 21);
      final profile = MedicalScreeningProfile(
        age: 28,
        weightKg: 74,
        isFemale: false,
        isScreened: true,
        lastDonationByType: {
          DonationType.wholeBlood: now.subtract(const Duration(days: 60)),
          DonationType.plateletApheresis: now.subtract(const Duration(days: 10)),
          DonationType.plasma: now.subtract(const Duration(days: 20)),
        },
      );

      final statuses = profile.evaluateDonationTypes(now: now);
      final whole =
          statuses.firstWhere((s) => s.type == DonationType.wholeBlood);
      final platelet =
          statuses.firstWhere((s) => s.type == DonationType.plateletApheresis);
      final plasma = statuses.firstWhere((s) => s.type == DonationType.plasma);
      final turkok =
          statuses.firstWhere((s) => s.type == DonationType.stemCellTurkok);

      expect(whole.isEligible, isFalse);
      expect(whole.remainingDays, 30); // 90 - 60

      expect(platelet.isEligible, isFalse);
      expect(platelet.remainingDays, 4); // 14 - 10

      expect(plasma.isEligible, isTrue);
      expect(plasma.remainingDays, 0);

      expect(turkok.isEligible, isTrue);
    });

    test('TÜRKÖK kök hücre gönüllülüğü 35 yaş üstünde kısıtlanır', () {
      const older = MedicalScreeningProfile(
        age: 42,
        weightKg: 70,
        isScreened: true,
      );
      final turkok = older
          .evaluateDonationTypes()
          .firstWhere((s) => s.type == DonationType.stemCellTurkok);
      expect(turkok.isEligible, isFalse);
      expect(turkok.summary, contains('18–35'));
    });

    test('Nadir alt grup seçimi ve TÜRKÖK kaydı provider üzerinden güncellenir',
        () {
      final notifier = MedicalEligibilityNotifier();
      expect(notifier.state.rareSubgroup, RareBloodSubgroup.none);
      expect(notifier.state.rareSubgroup.hasPriority, isFalse);

      notifier.updateRareAndTurkok(
        rareSubgroup: RareBloodSubgroup.rhNull,
        turkokRegistered: true,
      );

      expect(notifier.state.rareSubgroup, RareBloodSubgroup.rhNull);
      expect(notifier.state.rareSubgroup.hasPriority, isTrue);
      expect(notifier.state.turkokRegistered, isTrue);
    });
  });
}
