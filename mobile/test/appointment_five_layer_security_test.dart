import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/features/blood_bank/models/blood_bank_models.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/providers/blood_bank_provider.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/widgets/appointment_booking_sheet.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/widgets/appointment_prep_card.dart';

void main() {
  group('5 Katmanlı Randevu Güvenliği — State ve İş Mantığı', () {
    test('Katman 1: Tekil aktif randevu limiti ve SMS OTP zorunluluğu', () {
      final notifier = BloodBankNotifier();
      final date = DateTime(2026, 12, 26);

      // OTP doğrulanmadan randevu oluşturulamaz
      expect(
        () => notifier.bookAppointment(
          centerName: 'Kızılay Çapa Merkezi',
          approximateArea: 'Fatih',
          date: date,
          timeSlot: '09:30',
          bloodGroup: '0-',
          isOtpVerified: false,
          enforceGuards: true,
        ),
        throwsA(isA<AppointmentGuardException>()),
      );

      // OTP doğrulanınca ilk aktif randevu oluşur
      final first = notifier.bookAppointment(
        centerName: 'Kızılay Çapa Merkezi',
        approximateArea: 'Fatih',
        date: date,
        timeSlot: '09:30',
        bloodGroup: '0-',
        isOtpVerified: true,
        enforceGuards: true,
      );
      expect(first.status, AppointmentStatus.pendingConfirmation);
      expect(first.isOtpVerified, isTrue);
      expect(notifier.state.hasActiveAppointment, isTrue);

      // İkinci aktif randevu engellenir
      expect(
        () => notifier.bookAppointment(
          centerName: 'Kızılay Kadıköy Merkezi',
          approximateArea: 'Kadıköy',
          date: date,
          timeSlot: '16:30',
          bloodGroup: '0-',
          isOtpVerified: true,
          enforceGuards: true,
        ),
        throwsA(
          isA<AppointmentGuardException>().having(
            (e) => e.message,
            'message',
            contains('Mevcut aktif randevunuzu iptal etmeden'),
          ),
        ),
      );
    });

    test('Katman 2: 100 km üstü ve Bugün tarihli randevu ek onay gerektirir',
        () {
      expect(
        AppointmentDistanceGuard.requiresConfirmation(
          distanceKm: 145.0,
          dayOffset: 0,
        ),
        isTrue,
      );
      expect(
        AppointmentDistanceGuard.requiresConfirmation(
          distanceKm: 145.0,
          dayOffset: 1,
        ),
        isFalse,
      );
      expect(
        AppointmentDistanceGuard.requiresConfirmation(
          distanceKm: 45.0,
          dayOffset: 0,
        ),
        isFalse,
      );
    });

    test(
        'Katman 3: MHRS 12 saat kala onay, otomatik iptal ve slotun boşa çıkması',
        () {
      final notifier = BloodBankNotifier();
      final date = DateTime(2026, 12, 26);

      final beforeCap = notifier.state.getSlotCapacity(
        centerName: 'Kızılay Çapa',
        date: date,
        timeSlot: '09:30',
      );
      final apt = notifier.bookAppointment(
        centerName: 'Kızılay Çapa',
        approximateArea: 'Fatih',
        date: date,
        timeSlot: '09:30',
        bloodGroup: 'A+',
        isOtpVerified: true,
        enforceGuards: true,
      );

      final afterBookCap = notifier.state.getSlotCapacity(
        centerName: 'Kızılay Çapa',
        date: date,
        timeSlot: '09:30',
      );
      expect(afterBookCap.bookedCount, beforeCap.bookedCount + 1);

      // 12 saat kala hatırlatma simülasyonu
      notifier.triggerTwelveHourReminderSimulation(apt.id);
      expect(notifier.state.appointments.first.confirmationWindowOpen, isTrue);
      expect(
        notifier.state.alerts.any(
          (a) => a.type == AppointmentAlertType.confirmationReminder,
        ),
        isTrue,
      );

      // Onaylanmazsa otomatik iptal olur ve slot boşa düşer
      notifier.expireUnconfirmedAppointment(apt.id);
      expect(
        notifier.state.appointments.first.status,
        AppointmentStatus.cancelledUnconfirmed,
      );
      expect(notifier.state.activeAppointments, isEmpty);
      final afterExpireCap = notifier.state.getSlotCapacity(
        centerName: 'Kızılay Çapa',
        date: date,
        timeSlot: '09:30',
      );
      expect(afterExpireCap.bookedCount, beforeCap.bookedCount);
    });

    test(
        'Katman 4: 1. No-Show (-25 puan) ve 2. No-Show (15 gün online kısıtlama)',
        () {
      final notifier = BloodBankNotifier();
      final now = DateTime(2026, 12, 25, 10, 0);

      final apt1 = notifier.bookAppointment(
        centerName: 'Kızılay Kadıköy',
        approximateArea: 'Kadıköy',
        date: now,
        timeSlot: '09:30',
        bloodGroup: '0-',
        isOtpVerified: true,
        enforceGuards: true,
        now: now,
      );
      final res1 = notifier.markAppointmentNoShow(apt1.id, now: now);
      expect(res1, isNotNull);
      expect(res1!.trustScore, 75);
      expect(res1.noShowCount, 1);
      expect(res1.isRestricted, isFalse);

      final apt2 = notifier.bookAppointment(
        centerName: 'Kızılay Bakırköy',
        approximateArea: 'Bakırköy',
        date: now.add(const Duration(days: 1)),
        timeSlot: '16:30',
        bloodGroup: '0-',
        isOtpVerified: true,
        enforceGuards: true,
        now: now.add(const Duration(minutes: 5)),
      );
      final res2 = notifier.markAppointmentNoShow(
        apt2.id,
        now: now.add(const Duration(minutes: 10)),
      );
      expect(res2, isNotNull);
      expect(res2!.trustScore, 50);
      expect(res2.noShowCount, 2);
      expect(res2.isRestricted, isTrue);
      expect(notifier.state.trustProfile.isRestricted(now: now), isTrue);

      // Kısıtlı kullanıcı yeni randevu alamaz
      expect(
        () => notifier.bookAppointment(
          centerName: 'Kızılay Çapa',
          approximateArea: 'Fatih',
          date: now.add(const Duration(days: 2)),
          timeSlot: '09:30',
          bloodGroup: '0-',
          isOtpVerified: true,
          enforceGuards: true,
          now: now.add(const Duration(minutes: 15)),
        ),
        throwsA(
          isA<AppointmentGuardException>().having(
            (e) => e.message,
            'message',
            contains('online randevu alamazsınız'),
          ),
        ),
      );
    });

    test(
        'Katman 5: Dolu saatte yedek sıraya girme ve iptal sonrası anlık Boşluk Açıldı bildirimi',
        () {
      final notifier = BloodBankNotifier();
      final date = DateTime(2026, 12, 26);

      // 11:00 başlangıçta dolu gelir
      final fullCap = notifier.state.getSlotCapacity(
        centerName: 'Kızılay Çapa',
        date: date,
        timeSlot: '11:00',
      );
      expect(fullCap.isFull, isTrue);

      // Yedek sıraya gir
      final entry = notifier.joinWaitlist(
        centerName: 'Kızılay Çapa',
        approximateArea: 'Fatih',
        date: date,
        timeSlot: '11:00',
      );
      expect(
        notifier.state.isOnWaitlist(
          centerName: 'Kızılay Çapa',
          date: date,
          timeSlot: '11:00',
        ),
        isTrue,
      );

      // Slot açılması simüle edildiğinde Boşluk Açıldı bildirimi düşer ve kontenjan açılır
      notifier.simulateWaitlistSlotOpening(entry.id);
      expect(
        notifier.state.alerts.any(
          (a) => a.type == AppointmentAlertType.waitlistSlotOpened,
        ),
        isTrue,
      );
      final openedCap = notifier.state.getSlotCapacity(
        centerName: 'Kızılay Çapa',
        date: date,
        timeSlot: '11:00',
      );
      expect(openedCap.isFull, isFalse);
    });
  });

  group('5 Katmanlı Randevu Güvenliği — Widget UI Akışları', () {
    testWidgets(
        'Katman 1 & 2: Uzak mesafe (>100 km) onay kutusu ve SMS OTP modalı',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      DonationAppointment? booked;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    booked = await showModalBottomSheet<DonationAppointment>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const AppointmentSlotSheet(
                        centerName: 'Ankara Kızılay Kan Merkezi',
                        approximateArea: 'Çankaya, Ankara',
                        distanceKm: 450.0,
                        fixedTestOtpCode: '123456',
                      ),
                    );
                  },
                  child: const Text('Modal Aç'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Modal Aç'));
      await tester.pumpAndSettle();

      // Mesafe uyarısı görünmeli ve onay butonu kilitli olmalı
      expect(
        find.byKey(const Key('distance_consistency_warning_box')),
        findsOneWidget,
      );
      final confirmBtnBefore = tester.widget<ElevatedButton>(
        find.byKey(const Key('appointment_confirm_btn')),
      );
      expect(confirmBtnBefore.onPressed, isNull);

      // Checkbox işaretlenince onay butonu aktif olur
      final checkbox = find.byKey(const Key('distance_confirm_checkbox'));
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      final confirmBtnAfter = tester.widget<ElevatedButton>(
        find.byKey(const Key('appointment_confirm_btn')),
      );
      expect(confirmBtnAfter.onPressed, isNotNull);

      // Butona basınca hemen oluşturmaz, SMS OTP modalı açılır
      final confirmFinder = find.byKey(const Key('appointment_confirm_btn'));
      await tester.ensureVisible(confirmFinder);
      await tester.tap(confirmFinder);
      await tester.pumpAndSettle();

      expect(find.text('SMS Doğrulama Kodu (OTP)'), findsOneWidget);
      expect(booked, isNull);

      // Yanlış kod girilince hata verir
      await tester.enterText(find.byKey(const Key('otp_code_input')), '999999');
      await tester.tap(find.byKey(const Key('otp_verify_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Doğrulama kodu hatalı'), findsOneWidget);

      // Doğru kod girilince randevu kesinleşir
      await tester.enterText(find.byKey(const Key('otp_code_input')), '123456');
      await tester.tap(find.byKey(const Key('otp_verify_btn')));
      await tester.pumpAndSettle();

      expect(booked, isNotNull);
      expect(booked!.isOtpVerified, isTrue);
      expect(container.read(bloodBankProvider).activeAppointments.length, 1);
    });

    testWidgets(
        'Katman 3 & 4: AppointmentPrepCard onay, QR Geldi ve No-Show simülasyon butonları',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final apt = container.read(bloodBankProvider.notifier).bookAppointment(
            centerName: 'Kızılay Kadıköy',
            approximateArea: 'Kadıköy',
            date: DateTime(2026, 12, 26),
            timeSlot: '09:30',
            bloodGroup: '0-',
            isOtpVerified: true,
            enforceGuards: true,
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  final current =
                      ref.watch(bloodBankProvider).appointments.first;
                  return SingleChildScrollView(
                    child: AppointmentPrepCard(appointment: current),
                  );
                },
              ),
            ),
          ),
        ),
      );

      // Geliyorum, Randevuyu Onayla butonu çalışır
      await tester.tap(find.byKey(Key('confirm_attendance_btn_${apt.id}')));
      await tester.pumpAndSettle();
      expect(
        container.read(bloodBankProvider).appointments.first.status,
        AppointmentStatus.confirmed,
      );

      // No-Show simüle et butonu güven puanını düşürür
      final noShowBtn = find.byKey(Key('sim_noshow_btn_${apt.id}'));
      await tester.ensureVisible(noShowBtn);
      await tester.tap(noShowBtn);
      await tester.pumpAndSettle();
      expect(container.read(bloodBankProvider).trustProfile.trustScore, 75);
      expect(container.read(bloodBankProvider).trustProfile.noShowCount, 1);
    });

    testWidgets(
        'Katman 4 (Kesin Kilit): 2x No-Show sonrası modal kilitlenir, tarih/saat/buton disabled olur ve sıfırlama ile açılır',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(bloodBankProvider.notifier);
      final now = DateTime(2026, 12, 25, 10, 0);

      // 1. No-Show
      final apt1 = notifier.bookAppointment(
        centerName: 'Kızılay Çapa',
        approximateArea: 'Fatih',
        date: now,
        timeSlot: '09:30',
        bloodGroup: '0-',
        isOtpVerified: true,
        enforceGuards: true,
        now: now,
      );
      notifier.markAppointmentNoShow(apt1.id, now: now);

      // 2. No-Show -> 15 gün kısıtlama aktif
      final apt2 = notifier.bookAppointment(
        centerName: 'Kızılay Kadıköy',
        approximateArea: 'Kadıköy',
        date: now.add(const Duration(days: 1)),
        timeSlot: '16:30',
        bloodGroup: '0-',
        isOtpVerified: true,
        enforceGuards: true,
        now: now.add(const Duration(minutes: 5)),
      );
      notifier.markAppointmentNoShow(
        apt2.id,
        now: now.add(const Duration(minutes: 10)),
      );

      // enforceGuards: false olsa bile kısıtlı kullanıcı randevu oluşturamaz
      expect(
        () => notifier.bookAppointment(
          centerName: 'Kızılay Bakırköy',
          approximateArea: 'Bakırköy',
          date: now.add(const Duration(days: 2)),
          timeSlot: '09:30',
          bloodGroup: '0-',
          enforceGuards: false,
          now: now.add(const Duration(minutes: 15)),
        ),
        throwsA(isA<AppointmentGuardException>()),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: AppointmentSlotSheet(
                centerName: 'Kızılay Çapa Merkezi',
                approximateArea: 'Fatih, İstanbul',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Kırmızı kısıtlama uyarısı görünmeli
      expect(
        find.byKey(const Key('noshow_restriction_banner')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Üst üste randevuya gelmediğiniz için'),
        findsOneWidget,
      );

      // Tarih, saat ve onay butonu tamamen disabled olmalı
      final dayChip = tester.widget<ChoiceChip>(
        find.byKey(const Key('appointment_day_0')),
      );
      expect(dayChip.onSelected, isNull);

      final slotChip = tester.widget<ChoiceChip>(
        find.byKey(const Key('slot_chip_09:30')),
      );
      expect(slotChip.onSelected, isNull);

      final confirmBtn = tester.widget<ElevatedButton>(
        find.byKey(const Key('appointment_confirm_btn')),
      );
      expect(confirmBtn.onPressed, isNull);

      // Sıfırlama fonksiyonu kısıtlamayı kaldırır ve kontroller yeniden açılır
      notifier.resetTrustProfile();
      await tester.pumpAndSettle();

      expect(container.read(bloodBankProvider).trustProfile.noShowCount, 0);
      expect(container.read(bloodBankProvider).trustProfile.trustScore, 100);
      expect(
        container.read(bloodBankProvider).trustProfile.isRestricted(),
        isFalse,
      );
      expect(
        find.byKey(const Key('noshow_restriction_banner')),
        findsNothing,
      );

      final confirmBtnUnlocked = tester.widget<ElevatedButton>(
        find.byKey(const Key('appointment_confirm_btn')),
      );
      expect(confirmBtnUnlocked.onPressed, isNotNull);
    });
  });
}
