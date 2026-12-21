import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/features/blood_bank/models/blood_bank_models.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/providers/blood_bank_provider.dart';
import 'package:akilli_kan_bagisi/features/eligibility/models/medical_eligibility.dart';

void main() {
  group('Tıbbi Uygunluk ve Kronik Hastalık Taraması', () {
    test('Sağlıklı 18-65 yaş, >= 50 kg bağışçı uygun olarak değerlendirilir', () {
      const profile = MedicalScreeningProfile(
        age: 28,
        weightKg: 72,
        isScreened: true,
      );
      final result = profile.evaluate();
      expect(result.canDonate, isTrue);
      expect(result.status, MedicalEligibilityStatus.eligible);
      expect(result.reasons, isEmpty);
    });

    test('Kronik hastalığı (Hepatit / Kalp / Diyabet) olan kişi bağış yapamaz',
        () {
      const profile = MedicalScreeningProfile(
        age: 32,
        weightKg: 75,
        chronicConditionIds: {'hepatitis', 'insulin_diabetes'},
        isScreened: true,
      );
      final result = profile.evaluate();
      expect(result.canDonate, isFalse);
      expect(result.status, MedicalEligibilityStatus.permanentIneligible);
      expect(result.reasons.length, 2);
    });

    test('18 yaş altı veya 50 kg altı bağışa uygun değildir', () {
      const underAge = MedicalScreeningProfile(
        age: 16,
        weightKg: 60,
        isScreened: true,
      );
      expect(underAge.evaluate().canDonate, isFalse);
      expect(
        underAge.evaluate().status,
        MedicalEligibilityStatus.permanentIneligible,
      );

      const underWeight = MedicalScreeningProfile(
        age: 24,
        weightKg: 46,
        isScreened: true,
      );
      expect(underWeight.evaluate().canDonate, isFalse);
      expect(
        underWeight.evaluate().status,
        MedicalEligibilityStatus.temporaryDeferral,
      );
    });

    test('Son 12 ayda dövme veya son 14 günde antibiyotik geçici erteleme verir',
        () {
      const profile = MedicalScreeningProfile(
        age: 26,
        weightKg: 68,
        temporaryConditionIds: {'recent_tattoo_piercing', 'recent_infection'},
        isScreened: true,
      );
      final result = profile.evaluate();
      expect(result.canDonate, isFalse);
      expect(result.status, MedicalEligibilityStatus.temporaryDeferral);
      expect(result.deferralDays, 365);
    });
  });

  group('Kan Stoku, Uyumluluk Matrisi ve Online Randevu', () {
    test('0- genel verici olarak tüm 8 gruba kan verebilir, yalnızca 0- alabilir',
        () {
      final zeroNeg = BloodCompatibilityInfo.table['0-']!;
      expect(zeroNeg.canDonateTo.length, 8);
      expect(zeroNeg.canReceiveFrom, ['0-']);
    });

    test('Randevu oluşturma ve iptal etme akışı çalışır', () {
      final notifier = BloodBankNotifier();
      expect(notifier.state.criticalCount, greaterThan(0));

      final apt = notifier.bookAppointment(
        centerName: 'Türk Kızılay Kadıköy Merkezi',
        approximateArea: 'Kadıköy Rıhtım',
        date: DateTime(2026, 12, 22),
        timeSlot: '11:00',
        bloodGroup: '0-',
      );
      expect(apt.code.startsWith('AKB-'), isTrue);
      expect(notifier.state.activeAppointments.length, 1);

      notifier.cancelAppointment(apt.id);
      expect(notifier.state.activeAppointments, isEmpty);
    });
  });
}
