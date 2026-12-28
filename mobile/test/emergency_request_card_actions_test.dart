import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/features/blood_bank/providers/blood_bank_provider.dart';
import 'package:akilli_kan_bagisi/features/donor/models/donor_models.dart';
import 'package:akilli_kan_bagisi/features/donor/providers/donor_provider.dart';
import 'package:akilli_kan_bagisi/features/donor/repositories/donor_repository.dart';
import 'package:akilli_kan_bagisi/features/request/presentation/active_requests_page.dart';

class _StubDonorRepository extends DonorRepository {
  _StubDonorRepository(this.profile) : super(dio: Dio());

  final DonorProfileSummary profile;

  @override
  Future<DonorDashboardBundle> fetchDashboard({
    bool forceRefresh = false,
    String? fallbackName,
    String? fallbackBloodGroup,
  }) async {
    return DonorDashboardBundle(
      profile: profile,
      history: const [],
      badges: profile.evaluateBadges(),
    );
  }
}

void main() {
  group('EmergencyDonationEligibility birim testleri', () {
    test('uyumsuz kan grubu için randevu pasif ve açıklama mesajı döner', () {
      final result = EmergencyDonationEligibility.evaluate(
        donorBloodGroup: 'A+',
        requestedBloodGroup: '0-',
        lastWholeBloodDonationDate: null,
        isFemale: false,
        isMedicallyEligible: true,
      );

      expect(result.canBook, isFalse);
      expect(result.disabledLabel, 'Kan grubunuz uyumlu değil');
      expect(result.tooltipMessage, contains('A+'));
      expect(result.tooltipMessage, contains('0-'));
    });

    test(
        '90 günlük bekleme süresi dolmayan erkek bağışçı için üretimde pasif, demo modunda simüle edilebilir döner',
        () {
      final now = DateTime(2026, 6, 15);
      final prodResult = EmergencyDonationEligibility.evaluate(
        donorBloodGroup: '0-',
        requestedBloodGroup: 'A+',
        lastWholeBloodDonationDate: now.subtract(const Duration(days: 40)),
        isFemale: false,
        isMedicallyEligible: true,
        demoMode: false,
        now: now,
      );

      expect(prodResult.canBook, isFalse);
      expect(prodResult.isCooldownBlocked, isTrue);
      expect(prodResult.remainingCooldownDays, 50);
      expect(prodResult.isDemoSimulationAvailable, isFalse);
      expect(prodResult.isActionEnabled, isFalse);
      expect(prodResult.disabledLabel, 'Bağış süreniz henüz dolmadı');
      expect(prodResult.tooltipMessage, contains('50 gün'));

      final demoResult = EmergencyDonationEligibility.evaluate(
        donorBloodGroup: '0-',
        requestedBloodGroup: 'A+',
        lastWholeBloodDonationDate: now.subtract(const Duration(days: 40)),
        isFemale: false,
        isMedicallyEligible: true,
        demoMode: true,
        now: now,
      );

      expect(demoResult.canBook, isFalse);
      expect(demoResult.isCooldownBlocked, isTrue);
      expect(demoResult.remainingCooldownDays, 50);
      expect(demoResult.isDemoSimulationAvailable, isTrue);
      expect(demoResult.isActionEnabled, isTrue);
      expect(demoResult.disabledLabel, 'Bağış süreniz henüz dolmadı');
    });

    test(
        'demo simülasyon randevusu gerçek slot kontenjanını ve güven puanını etkilemez',
        () {
      final notifier = BloodBankNotifier();
      final date = DateTime(2026, 12, 26);

      final beforeCap = notifier.state.getSlotCapacity(
        centerName: 'İstanbul Tıp Fakültesi Hastanesi',
        date: date,
        timeSlot: '09:30',
      );

      final demoApt = notifier.bookAppointment(
        centerName: 'İstanbul Tıp Fakültesi Hastanesi',
        approximateArea: 'Fatih, İstanbul',
        date: date,
        timeSlot: '09:30',
        bloodGroup: '0-',
        isOtpVerified: true,
        emergencyProtocolNo: 'PRT-2026-8412',
        isDemoSimulation: true,
      );

      expect(demoApt.isDemoSimulation, isTrue);
      expect(demoApt.code, startsWith('DEMO-'));
      expect(notifier.state.hasActiveAppointment, isFalse);

      final afterCap = notifier.state.getSlotCapacity(
        centerName: 'İstanbul Tıp Fakültesi Hastanesi',
        date: date,
        timeSlot: '09:30',
      );
      expect(afterCap.bookedCount, beforeCap.bookedCount);

      final scoreBefore = notifier.state.trustProfile.trustScore;
      notifier.markAppointmentArrived(demoApt.id);
      expect(notifier.state.trustProfile.trustScore, scoreBefore);
    });

    test('uyumlu kan grubu ve bekleme süresi dolmuş bağışçı için aktif döner',
        () {
      final now = DateTime(2026, 6, 15);
      final result = EmergencyDonationEligibility.evaluate(
        donorBloodGroup: '0-',
        requestedBloodGroup: 'A+',
        lastWholeBloodDonationDate: now.subtract(const Duration(days: 100)),
        isFemale: false,
        isMedicallyEligible: true,
        now: now,
      );

      expect(result.canBook, isTrue);
      expect(result.disabledLabel, isNull);
    });
  });

  group('ActiveRequestsPage aksiyon butonları widget testleri', () {
    testWidgets(
      'Şüpheli Talep Bildir kaldırılır; uyumlu ve uygun bağışçı randevu modalını protokol koduyla açar',
      (tester) async {
        final eligibleProfile = DonorProfileSummary(
          donorName: 'Uygun Bağışçı',
          bloodGroup: '0-',
          gender: DonorGender.male,
          totalDonations: 2,
          emergencyDonations: 1,
          lastDonationDate: DateTime.now().subtract(const Duration(days: 110)),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              donorRepositoryProvider.overrideWithValue(
                _StubDonorRepository(eligibleProfile),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: ActiveRequestsPage(onCreateNewRequest: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Şüpheli Talep Bildir'), findsNothing);
        expect(find.text('Doğrulanmış Kurumsal Talep'), findsWidgets);
        expect(find.text('Bağış İçin Randevu Al'), findsWidgets);
        expect(find.text('Canlı Paylaş'), findsWidgets);

        final firstBookBtnFinder =
            find.byKey(const Key('book_donation_btn_req-101'));
        expect(firstBookBtnFinder, findsOneWidget);
        final bookBtn = tester.widget<ElevatedButton>(firstBookBtnFinder);
        expect(bookBtn.onPressed, isNotNull);

        await tester.tap(firstBookBtnFinder);
        await tester.pumpAndSettle();

        // Tıbbi uygunluk ön tarama ekranı açılır; yaş/kilo ve beyanı doldurup tarih/saat modalına geç
        expect(find.text('Randevu Öncesi Tıbbi Uygunluk'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('screening_age_field')),
          '28',
        );
        await tester.enterText(
          find.byKey(const Key('screening_weight_field')),
          '72',
        );
        await tester.pumpAndSettle();
        final honestyCheckbox =
            find.byKey(const Key('screening_honesty_checkbox'));
        await tester.ensureVisible(honestyCheckbox);
        await tester.tap(honestyCheckbox);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('screening_confirm_button')));
        await tester.pumpAndSettle();

        // Randevu modalında ilgili hastane ve maskelenmiş acil talep protokolü otomatik seçilidir
        expect(
          find.byKey(const Key('appointment_emergency_protocol_badge')),
          findsOneWidget,
        );
        expect(find.textContaining('PRT-****-8412'), findsWidgets);
      },
    );

    testWidgets(
      'uyumsuz kan grubunda randevu pasif + neden etiketi görünür, Canlı Paylaş aktif kalır',
      (tester) async {
        final abPlusProfile = DonorProfileSummary(
          donorName: 'AB+ Bağışçı',
          bloodGroup: 'AB+',
          gender: DonorGender.male,
          totalDonations: 1,
          emergencyDonations: 0,
          lastDonationDate: DateTime.now().subtract(const Duration(days: 150)),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              donorRepositoryProvider.overrideWithValue(
                _StubDonorRepository(abPlusProfile),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: ActiveRequestsPage(onCreateNewRequest: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // req-101 (0-) AB+ bağışçı için uyumsuz -> buton pasif, etiket görünür
        final bookBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('book_donation_btn_req-101')),
        );
        expect(bookBtn.onPressed, isNull);
        expect(
          find.byKey(const Key('donate_disabled_reason_req-101')),
          findsOneWidget,
        );
        expect(find.text('Kan grubunuz uyumlu değil'), findsWidgets);

        // Canlı Paylaş butonu her durumda aktif kalır
        final shareBtn = tester.widget<OutlinedButton>(
          find.byKey(const Key('live_share_btn_req-101')),
        );
        expect(shareBtn.onPressed, isNotNull);
      },
    );

    testWidgets(
      'dar mobil ekranda (320px) butonlar taşma (overflow) yapmadan hizalanır',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final cooldownProfile = DonorProfileSummary(
          donorName: 'Bekleme Süresindeki Bağışçı',
          bloodGroup: '0-',
          gender: DonorGender.male,
          totalDonations: 2,
          emergencyDonations: 1,
          lastDonationDate: DateTime.now().subtract(const Duration(days: 30)),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              donorRepositoryProvider.overrideWithValue(
                _StubDonorRepository(cooldownProfile),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: ActiveRequestsPage(onCreateNewRequest: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Bağış süreniz henüz dolmadı'), findsWidgets);
        expect(find.text('Canlı Paylaş'), findsWidgets);
      },
    );

    testWidgets(
      'DEMO_MODE=true iken bekleme süresindeki bağışçı sarı uyarı + kalan gün görür ve simülasyon modalını protokol koduyla açar',
      (tester) async {
        final cooldownProfile = DonorProfileSummary(
          donorName: 'Bekleme Süresindeki Bağışçı',
          bloodGroup: '0-',
          gender: DonorGender.male,
          totalDonations: 2,
          emergencyDonations: 1,
          lastDonationDate: DateTime.now().subtract(const Duration(days: 63)),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              donorRepositoryProvider.overrideWithValue(
                _StubDonorRepository(cooldownProfile),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: ActiveRequestsPage(
                  onCreateNewRequest: () {},
                  demoModeOverride: true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bağış süreniz henüz dolmadı'), findsWidgets);
        expect(
          find.byKey(const Key('cooldown_remaining_days_req-101')),
          findsOneWidget,
        );
        expect(find.text('27 gün kaldı'), findsWidgets);
        expect(
          find.text('Bağış İçin Randevu Al (Simüle Et)'),
          findsWidgets,
        );
        expect(find.byKey(const Key('demo_mode_tag_req-101')), findsOneWidget);

        final simBtnFinder = find.byKey(const Key('book_donation_btn_req-101'));
        final simBtn = tester.widget<ElevatedButton>(simBtnFinder);
        expect(simBtn.onPressed, isNotNull);

        await tester.tap(simBtnFinder);
        await tester.pumpAndSettle();

        // Modal üstünde Demo Simülasyonu bilgi bandı ve protokol kodu görünür
        expect(
          find.byKey(const Key('demo_simulation_info_banner')),
          findsOneWidget,
        );
        expect(
          find.text(
            'Demo Simülasyonu: Bekleme süreniz dolmadığı için bu işlem canlı sistemde engellenir. Şu an yalnızca randevu akışını test ediyorsunuz.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('appointment_emergency_protocol_badge')),
          findsOneWidget,
        );
        expect(find.textContaining('PRT-****-8412'), findsWidgets);
      },
    );

    testWidgets(
      'DEMO_MODE=false iken bekleme süresindeki bağışçıda buton pasif (disabled) kalır',
      (tester) async {
        final cooldownProfile = DonorProfileSummary(
          donorName: 'Bekleme Süresindeki Bağışçı',
          bloodGroup: '0-',
          gender: DonorGender.male,
          totalDonations: 2,
          emergencyDonations: 1,
          lastDonationDate: DateTime.now().subtract(const Duration(days: 63)),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              donorRepositoryProvider.overrideWithValue(
                _StubDonorRepository(cooldownProfile),
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: ActiveRequestsPage(
                  onCreateNewRequest: () {},
                  demoModeOverride: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bağış süreniz henüz dolmadı'), findsWidgets);
        expect(find.text('27 gün kaldı'), findsWidgets);
        expect(find.byKey(const Key('demo_mode_tag_req-101')), findsNothing);
        expect(find.text('Bağış İçin Randevu Al'), findsWidgets);

        final bookBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('book_donation_btn_req-101')),
        );
        expect(bookBtn.onPressed, isNull);

        final shareBtn = tester.widget<OutlinedButton>(
          find.byKey(const Key('live_share_btn_req-101')),
        );
        expect(shareBtn.onPressed, isNotNull);
      },
    );
  });
}
