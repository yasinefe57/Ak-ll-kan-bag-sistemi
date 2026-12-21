import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/l10n/app_localizations.dart';
import 'package:akilli_kan_bagisi/core/security/audit_log.dart';
import 'package:akilli_kan_bagisi/core/theme/accessibility_provider.dart';
import 'package:akilli_kan_bagisi/core/theme/app_theme.dart';
import 'package:akilli_kan_bagisi/features/campaigns/models/campaign_models.dart';
import 'package:akilli_kan_bagisi/features/campaigns/presentation/campaigns_page.dart';
import 'package:akilli_kan_bagisi/features/campaigns/providers/campaigns_provider.dart';
import 'package:akilli_kan_bagisi/features/eligibility/services/eligibility_assistant_engine.dart';
import 'package:akilli_kan_bagisi/features/eligibility/widgets/eligibility_assistant_sheet.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/models/cold_chain_models.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/providers/cold_chain_provider.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/widgets/cold_chain_monitor_card.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/widgets/post_donation_safety_card.dart';
import 'package:akilli_kan_bagisi/features/notifications/models/notification_models.dart';
import 'package:akilli_kan_bagisi/features/notifications/providers/quiet_hours_provider.dart';
import 'package:akilli_kan_bagisi/features/request/models/blood_request_model.dart';

void main() {
  group('Faz V2-7: Soğuk Zincir & Bağış Sonrası Güvenlik', () {
    test('Soğuk zincir 2–6°C dışı sıcaklıkta alarm üretir ve Audit Log yazar', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final cc = container.read(coldChainProvider.notifier);
      final initialState = container.read(coldChainProvider);
      expect(initialState.activeBreachCount, 0);

      // Güvenli aralık içi ölçüm (4.5°C) alarm üretmez
      final safeAlert = cc.recordTemperatureSample(
        unitId: 'cc-unit-1',
        temperatureC: 4.5,
      );
      expect(safeAlert, isNull);
      expect(container.read(coldChainProvider).activeBreachCount, 0);

      // Üst sınır aşımı (7.4°C) alarm üretir ve Audit Log'a yazar
      final highAlert = cc.simulateBreach('cc-unit-1', highTemp: true);
      expect(highAlert, isNotNull);
      expect(highAlert!.temperatureC, 7.4);
      expect(container.read(coldChainProvider).activeBreachCount, 1);

      final logs = container.read(auditLogProvider);
      expect(
        logs.any((l) => l.action == AuditAction.coldChainBreachAlert),
        isTrue,
      );

      // Stabilize edildiğinde aktif alarm kapanır
      cc.stabilizeUnit('cc-unit-1');
      expect(container.read(coldChainProvider).activeBreachCount, 0);
    });

    test('Bağış sonrası 24 saat penceresi ve yan etki bildirimi Audit Log yazar', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final now = DateTime(2026, 12, 21, 14, 0);
      expect(
        PostDonationSafetyNotifier.isWithin24Hours(
          now.subtract(const Duration(hours: 5)),
          now: now,
        ),
        isTrue,
      );
      expect(
        PostDonationSafetyNotifier.isWithin24Hours(
          now.subtract(const Duration(hours: 26)),
          now: now,
        ),
        isFalse,
      );

      final safety = container.read(postDonationSafetyProvider.notifier);
      final report = safety.submitReport(
        donationId: 'don-99',
        donorName: 'Ahmet Yılmaz',
        bloodGroup: '0-',
        symptoms: const [
          PostDonationSymptom.dizziness,
          PostDonationSymptom.fatigue,
        ],
        severity: PostDonationSeverity.moderate,
        note: 'Hafif baş dönmesi oldu',
        now: now,
      );

      expect(report.donorNameMasked, 'A*** Y***');
      expect(report.medicalGuidance, isNotEmpty);
      expect(container.read(postDonationSafetyProvider).reports.length, 1);
      expect(
        container
            .read(auditLogProvider)
            .any((l) => l.action == AuditAction.postDonationSideEffectReported),
        isTrue,
      );
    });

    testWidgets('PostDonationSafetyCard 24 saat içinde aktif form gösterir',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: PostDonationSafetyCard(
                  donationId: 'don-1',
                  donorName: 'Mehmet Demir',
                  bloodGroup: 'A+',
                  lastDonationAt:
                      DateTime.now().subtract(const Duration(hours: 3)),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('post_donation_safety_card')), findsOneWidget);
      await tester.tap(find.byKey(const Key('symptom_chip_dizziness')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('post_donation_submit_btn')));
      await tester.pump();

      expect(find.byKey(const Key('post_donation_guidance_box')), findsOneWidget);
    });

    testWidgets('ColdChainMonitorCard ihlal simülasyonu ile alarm bandı açar',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: ColdChainMonitorCard(portalLabel: 'Test Portalı'),
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('cold_chain_monitor_card')), findsOneWidget);
      await tester.tap(find.byKey(const Key('cold_chain_sim_high_cc-unit-1')));
      await tester.pump();

      expect(
        find.byKey(const Key('cold_chain_breach_banner_cc-unit-1')),
        findsOneWidget,
      );
    });
  });

  group('Faz V2-7: Akıllı Uygunluk Asistanı & Sessiz Saatler', () {
    test('Uygunluk asistanı antibiyotik, dövme, diş ve temel kriterlere doğru yanıt verir',
        () {
      final abx = EligibilityAssistantEngine.answer(
        'Antibiyotik kullandım verebilir miyim?',
      );
      expect(abx.verdict, AssistantVerdict.temporaryDeferral);
      expect(abx.deferralPeriod, contains('14'));

      final tattoo = EligibilityAssistantEngine.answer(
        'Dövme yaptırdım kaç ay beklemeliyim?',
      );
      expect(tattoo.verdict, AssistantVerdict.temporaryDeferral);
      expect(tattoo.deferralPeriod, contains('12'));

      final tooth = EligibilityAssistantEngine.answer(
        'Diş çektirdim uygun muyum?',
      );
      expect(tooth.verdict, AssistantVerdict.temporaryDeferral);
      expect(tooth.deferralPeriod, contains('7'));

      final criteria = EligibilityAssistantEngine.answer(
        'Yaş, kilo ve hemoglobin şartları nelerdir?',
      );
      expect(criteria.verdict, AssistantVerdict.eligible);
    });

    testWidgets('EligibilityAssistantSheet hızlı soru çipiyle yanıt üretir',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: EligibilityAssistantSheet(),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('assistant_quick_chip_0')));
      await tester.pumpAndSettle();

      expect(find.textContaining('14 Gün'), findsWidgets);
    });

    test('Sessiz Saatler normal çağrıyı susturur, kendi grubunda Kritik veya Afette geçirir',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final qh = container.read(quietHoursProvider.notifier);
      final night = DateTime(2026, 12, 21, 2, 30); // 23:00-08:00 içinde
      final noon = DateTime(2026, 12, 21, 12, 0); // dışında

      final normalCall = EmergencyCallNotification(
        id: 'n1',
        requestId: 'r1',
        bloodGroup: 'A+',
        hospitalName: 'Test Hastanesi',
        approximateArea: 'Merkez',
        distanceKm: 2.0,
        urgency: RequestUrgency.normal,
        unitsNeeded: 1,
        receivedAt: night,
      );
      final ownCriticalCall = EmergencyCallNotification(
        id: 'n2',
        requestId: 'r2',
        bloodGroup: '0-',
        hospitalName: 'Acil Tıp',
        approximateArea: 'Merkez',
        distanceKm: 1.1,
        urgency: RequestUrgency.critical,
        unitsNeeded: 2,
        receivedAt: night,
      );

      // Gece normal çağrı susturulur
      final dNormalNight = qh.evaluateDelivery(
        notification: normalCall,
        userBloodGroup: '0-',
        isCrisisModeActive: false,
        now: night,
      );
      expect(dNormalNight.wasSuppressed, isTrue);
      expect(dNormalNight.shouldDeliverImmediately, isFalse);

      // Gece kendi kan grubunda KRİTİK çağrı sessiz saatleri aşar
      final dOwnCritical = qh.evaluateDelivery(
        notification: ownCriticalCall,
        userBloodGroup: '0-',
        isCrisisModeActive: false,
        now: night,
      );
      expect(dOwnCritical.shouldDeliverImmediately, isTrue);
      expect(dOwnCritical.bypassedQuietHours, isTrue);

      // Afet/Kriz modunda gece çağrısı sessiz saatleri aşar
      final dCrisis = qh.evaluateDelivery(
        notification: normalCall,
        userBloodGroup: '0-',
        isCrisisModeActive: true,
        now: night,
      );
      expect(dCrisis.shouldDeliverImmediately, isTrue);
      expect(dCrisis.bypassedQuietHours, isTrue);

      // Gündüz normal çağrı doğrudan iletilir
      final dNoon = qh.evaluateDelivery(
        notification: normalCall,
        userBloodGroup: '0-',
        isCrisisModeActive: false,
        now: noon,
      );
      expect(dNoon.shouldDeliverImmediately, isTrue);
      expect(dNoon.wasSuppressed, isFalse);
    });
  });

  group('Faz V2-7: Üniversite/Kurumsal Kampanyalar & Mobil Kan Otobüsü', () {
    test('Kurum koduyla katılım, liderlik sıralaması ve Kan Otobüsü Komuta akışı',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(campaignsProvider.notifier);

      // Geçersiz kod null döner
      expect(notifier.joinByCode('YOK-123'), isNull);

      // ITU-2026 ile katılım
      final joined = notifier.joinByCode('itu-2026');
      expect(joined, isNotNull);
      expect(joined!.code, 'ITU-2026');
      expect(container.read(campaignsProvider).joinedGroup?.code, 'ITU-2026');

      // Liderlik tablosu üniteye göre azalan sıralı
      final board = container.read(campaignsProvider).leaderboard;
      expect(board.first.currentUnits >= board.last.currentUnits, isTrue);

      // Mobil Kan Otobüsü talebi -> Komuta Merkezi kuyruğuna düşer & KVKK maskeli
      final req = notifier.submitMobileBusRequest(
        institutionName: 'Boğaziçi Üniversitesi',
        contactName: 'Ayşe Demir',
        contactPhone: '05321234567',
        city: 'İstanbul',
        campusAddress: 'Güney Kampüs Meydanı',
        targetDate: DateTime(2026, 12, 28),
        estimatedDonors: 150,
      );
      expect(req.contactNameMasked, 'A*** D***');
      expect(req.contactPhoneMasked, '05** *** ** 67');
      expect(req.status, MobileBusRequestStatus.pending);

      // Komuta Merkezi onaylar -> Audit Log'a yazılır
      final planned = notifier.updateBusRequestStatus(
        requestId: req.id,
        status: MobileBusRequestStatus.planned,
      );
      expect(planned?.status, MobileBusRequestStatus.planned);
      final logs = container.read(auditLogProvider);
      expect(logs.any((l) => l.action == AuditAction.mobileBusRequested), isTrue);
      expect(logs.any((l) => l.action == AuditAction.mobileBusPlanned), isTrue);
    });

    testWidgets('CampaignsPage kurum koduyla katılır ve aktif grup kartını gösterir',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: CampaignsPage()),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('campaign_code_field')),
        'ODTU-KAN',
      );
      await tester.tap(find.byKey(const Key('campaign_join_btn')));
      await tester.pump();

      expect(find.byKey(const Key('joined_campaign_card')), findsOneWidget);
      expect(find.textContaining('ODTU-KAN'), findsWidgets);
    });
  });

  group('Faz V2-7: WCAG Erişilebilirlik & TR/EN Çoklu Dil (i18n)', () {
    test('Yüksek Kontrast Modu ve Yazı Boyutu ölçekleme değerleri doğru güncellenir',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final a11y = container.read(accessibilityProvider.notifier);
      a11y.reset();
      expect(container.read(accessibilityProvider).highContrast, isFalse);
      expect(
        container.read(accessibilityProvider).textScale,
        TextScaleOption.normal,
      );

      a11y.setHighContrast(true);
      a11y.setTextScale(TextScaleOption.extraLarge);
      expect(container.read(accessibilityProvider).highContrast, isTrue);
      expect(container.read(accessibilityProvider).textScale.factor, 1.30);

      // High contrast theme geçerli şekilde üretilir
      final hcTheme = AppTheme.highContrastTheme;
      expect(hcTheme.scaffoldBackgroundColor, Colors.white);

      // Temizle
      a11y.reset();
    });

    test('TR / EN anlık dil değişimi tüm temel anahtarları çevirir', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final loc = container.read(localeProvider.notifier);
      loc.setLanguage(AppLanguage.tr);
      expect(container.read(l10nProvider).t('nav_home'), 'Ana Sayfa');
      expect(container.read(l10nProvider).t('nav_campaigns'), 'Kampanyalar');

      loc.toggleLanguage();
      expect(container.read(localeProvider), AppLanguage.en);
      expect(container.read(l10nProvider).t('nav_home'), 'Home');
      expect(container.read(l10nProvider).t('nav_campaigns'), 'Campaigns');
      expect(
        container.read(l10nProvider).t('nav_ministry_command'),
        'National Command',
      );

      // Varsayılana döndür
      loc.setLanguage(AppLanguage.tr);
    });
  });
}
