import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/security/audit_log.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/genotypic_matching_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/presentation/hospital_portal_page.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/genotypic_matching_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/widgets/genotypic_matching_panel.dart';
import 'package:akilli_kan_bagisi/features/hospital/widgets/rare_blood_escalation_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/digital_twin_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/irdp_rare_network_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/presentation/ministry_command_page.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/digital_twin_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/federated_learning_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/irdp_rare_network_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/digital_twin_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/federated_learning_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/irdp_rare_network_panel.dart';

void main() {
  group('Faz V2-11 Ar-Ge Katmanı Birim Testleri', () {
    test('Dijital İkiz 72 saatlik darboğaz ve tek tık otonom emir onayı', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final initial = container.read(digitalTwinProvider);
      expect(initial.horizonHours, 72);
      expect(initial.bottleneckCount, greaterThan(0));
      expect(initial.orders, isNotEmpty);

      final firstOrder = initial.orders.first;
      expect(firstOrder.directiveText, contains('sevkiyatıyla'));
      expect(firstOrder.status, AutonomousOrderStatus.pending);

      container.read(digitalTwinProvider.notifier).approveOrder(firstOrder.id);

      final updated = container.read(digitalTwinProvider);
      final approved = updated.orders.firstWhere((o) => o.id == firstOrder.id);
      expect(approved.status, AutonomousOrderStatus.approved);

      final logs = container.read(auditLogProvider);
      expect(
        logs.any((l) => l.action == AuditAction.digitalTwinOrderApproved),
        isTrue,
      );
    });

    test('Genotipik Eşleştirme uyum skoru, risk seviyesi ve KVKK maskeleme', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(genotypicMatchingProvider);
      final patient = state.selectedPatient;
      expect(patient.maskedName, contains('***'));
      expect(patient.maskedProtocolNo, contains('****'));

      final matches =
          container.read(genotypicMatchingProvider.notifier).currentMatches();
      expect(matches, isNotEmpty);
      expect(matches.first.matchScorePercent, 100);
      expect(matches.first.riskLevel, AlloimmunizationRiskLevel.low);

      container
          .read(genotypicMatchingProvider.notifier)
          .toggleDonorInPool('DNR-GEN-219');
      expect(
        container.read(genotypicMatchingProvider).activeReservedCodes,
        contains('DNR-GEN-219'),
      );
    });

    test('Federe Öğrenme sıfır ham PII garantisi ve eğitim turu ilerlemesi', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final before = container.read(federatedLearningProvider);
      expect(before.zeroRawDataShared, isTrue);

      container.read(federatedLearningProvider.notifier).runNextRound();
      final after = container.read(federatedLearningProvider);

      expect(after.currentRound, before.currentRound + 1);
      expect(after.consumedEpsilon, greaterThan(before.consumedEpsilon));
      expect(after.zeroRawDataShared, isTrue);
    });

    test(
      'IRDP / WHO RBAC: Hastane/Hekim doğrudan uluslararası stok ve sınır ötesi talep açamaz',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final notifier = container.read(irdpRareNetworkProvider.notifier);

        // Hastane / Hekim uluslararası stok sorgulayamaz.
        expect(
          () => notifier.queryInternationalCryoStocks(actorRole: 'hospital'),
          throwsA(isA<IrdpAuthorizationException>()),
        );
        expect(
          () => notifier.queryInternationalCryoStocks(actorRole: 'doctor'),
          throwsA(isA<IrdpAuthorizationException>()),
        );

        // Bakanlık stokları sorgulayabilir.
        final rhNullBanks = notifier.queryInternationalCryoStocks(
          actorRole: 'ministry',
          phenotype: UltraRarePhenotype.rhNull,
        );
        expect(rhNullBanks, isNotEmpty);

        // Hastane / Hekim doğrudan sınır ötesi talep oluşturamaz.
        expect(
          () => notifier.createCrossBorderRequest(
            sourceBank: rhNullBanks.first,
            units: 1,
            requestingHospital: 'Ankara Şehir Hastanesi',
            actorRole: 'hospital',
          ),
          throwsA(isA<IrdpAuthorizationException>()),
        );

        // Yetkisiz erişim denemeleri Audit Log'a kaydedilir.
        final logs = container.read(auditLogProvider);
        expect(
          logs.any((l) => l.action == AuditAction.irdpAccessDenied),
          isTrue,
        );
      },
    );

    test(
      'Eskalasyon → Bakanlık Onayı → IRDP Sınır Ötesi Talep → Otomatik Durum Güncelleme ve Audit Log',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final notifier = container.read(irdpRareNetworkProvider.notifier);

        // 1. Hekim eskalasyon bildirimi oluşturur.
        final esc = notifier.submitRareBloodEscalation(
          phenotype: UltraRarePhenotype.rhNull,
          unitsNeeded: 2,
          urgency: RareBloodUrgency.critical,
          caseCode: 'VAKA-ANK-9901',
          clinicalJustification:
              'Acil travma cerrahisinde Rh null (Altın Kan) saptandı.',
          hospitalName: 'Ankara Şehir Hastanesi',
          actorRole: 'hospital',
        );
        expect(esc.status, RareBloodEscalationStatus.underMinistryReview);

        // 2. Bakanlık "Ulusal Stokta Yok / Uluslararası Ağa Yönlendir" onayı
        //    vermeden bu eskalasyon için sınır ötesi talep başlatılamaz.
        final rhNullBanks = notifier.queryInternationalCryoStocks(
          actorRole: 'ministry',
          phenotype: UltraRarePhenotype.rhNull,
        );
        expect(
          () => notifier.createCrossBorderRequest(
            sourceBank: rhNullBanks.first,
            units: 1,
            requestingHospital: esc.hospitalName,
            actorRole: 'ministry',
            escalationId: esc.id,
          ),
          throwsA(isA<IrdpWorkflowException>()),
        );

        // 3. Bakanlık ulusal stok yok onayını verir.
        final cleared = notifier.approveNationalStockExhausted(
          escalationId: esc.id,
          actorRole: 'ministry',
        );
        expect(cleared.nationalStockExhaustedApproved, isTrue);
        expect(cleared.status, RareBloodEscalationStatus.scanningNationalStock);

        // 4. Bakanlık sınır ötesi talebi başlatır -> hastane durumu otomatik güncellenir.
        final req = notifier.createCrossBorderRequest(
          sourceBank: rhNullBanks.first,
          units: 1,
          requestingHospital: esc.hospitalName,
          actorRole: 'ministry',
          escalationId: esc.id,
        );
        expect(req.irdpCode, startsWith('IRDP-TR-2026-'));
        expect(req.status, IrdpRequestStatus.submitted);

        final afterInit = container
            .read(irdpRareNetworkProvider)
            .escalations
            .firstWhere((e) => e.id == esc.id);
        expect(
          afterInit.status,
          RareBloodEscalationStatus.internationalProcessInitiated,
        );
        expect(afterInit.linkedIrdpCode, req.irdpCode);

        // 5. Bakanlık talebi ilerletir -> hastane durumu "Onaylandı / Sevk Aşamasında" olur.
        notifier.advanceRequestStatus(req.irdpCode, actorRole: 'ministry');
        final updatedReq =
            container.read(irdpRareNetworkProvider).requests.first;
        expect(updatedReq.status, IrdpRequestStatus.thawingAndCustoms);

        final afterDispatch = container
            .read(irdpRareNetworkProvider)
            .escalations
            .firstWhere((e) => e.id == esc.id);
        expect(
          afterDispatch.status,
          RareBloodEscalationStatus.approvedAndDispatched,
        );

        // 6. Audit Log tüm adımları rol ve zaman damgasıyla kaydeder.
        final logs = container.read(auditLogProvider);
        expect(
          logs.any(
            (l) =>
                l.action == AuditAction.rareBloodEscalationSubmitted &&
                l.actorRole == 'hospital',
          ),
          isTrue,
        );
        expect(
          logs.any(
            (l) =>
                l.action == AuditAction.rareBloodEscalationForwardedToIrdp &&
                l.actorRole == 'ministry',
          ),
          isTrue,
        );
        expect(
          logs.any(
            (l) =>
                l.action == AuditAction.irdpCrossBorderRequested &&
                l.actorRole == 'ministry',
          ),
          isTrue,
        );
      },
    );
  });

  group('Faz V2-11 Lazy-Loading, RBAC ve Responsive Widget Testleri', () {
    testWidgets('Komuta Merkezi V2-11 sekmeleri lazy-load çalışır',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: Scaffold(body: MinistryCommandPage())),
        ),
      );
      await tester.pumpAndSettle();

      // Başlangıçta V2-11 panelleri yüklenmemiştir (lazy loading).
      expect(find.byKey(const Key('digital_twin_header_card')), findsNothing);
      expect(
        find.byKey(const Key('federated_learning_summary_card')),
        findsNothing,
      );

      // Federe AI sekmesi Ulusal Komuta ana sayfasından kaldırıldı; yerine Kriz Masası & Sevkiyat var.
      expect(
        find.byKey(const Key('ministry_mode_federatedLearning')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('national_crisis_dispatch_panel')),
        findsOneWidget,
      );

      final twinChip = find.byKey(const Key('ministry_mode_digitalTwin'));
      await tester.ensureVisible(twinChip);
      await tester.tap(twinChip);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('digital_twin_header_card')),
        findsOneWidget,
      );

      final irdpChip = find.byKey(const Key('ministry_mode_irdpNetwork'));
      await tester.ensureVisible(irdpChip);
      await tester.tap(irdpChip);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('irdp_network_header_card')),
        findsOneWidget,
      );
      expect(find.text('Gelen Nadir Kan Eskalasyonları'), findsOneWidget);
    });

    testWidgets(
      'Hastane Portalında WHO/IRDP kaldırılmıştır; yerine Bakanlığa Nadir Kan Eskalasyonu açılır',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(home: Scaffold(body: HospitalPortalPage())),
          ),
        );
        await tester.pumpAndSettle();

        // WHO / IRDP uluslararası ağ çipi ve kriyoprezervasyon stokları Hastane Portalında yoktur.
        expect(find.byKey(const Key('hospital_rnd_irdp_chip')), findsNothing);
        expect(find.textContaining('Swiss Transfusion SRC'), findsNothing);
        expect(find.textContaining('Sınır Ötesi Acil Talep Oluştur'), findsNothing);

        final genotypicChip =
            find.byKey(const Key('hospital_rnd_genotypic_chip'));
        await tester.ensureVisible(genotypicChip);
        await tester.tap(genotypicChip);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('genotypic_patient_card')), findsOneWidget);

        final escalationChip =
            find.byKey(const Key('hospital_rnd_rare_escalation_chip'));
        await tester.ensureVisible(escalationChip);
        await tester.tap(escalationChip);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('rare_escalation_form_card')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('irdp_network_header_card')), findsNothing);
      },
    );

    testWidgets(
      'IrdpRareNetworkPanel hospital rolüyle çağrılırsa RBAC erişim engeli gösterir',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: IrdpRareNetworkPanel(
                  actorRole: 'hospital',
                  requestingHospital: 'İstanbul Şehir Hastanesi',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('irdp_access_denied_card')), findsOneWidget);
        expect(find.byKey(const Key('irdp_network_header_card')), findsNothing);
      },
    );

    testWidgets('Tüm Faz V2-11 panelleri 360x640 mobilde taşmasız render olur',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    DigitalTwinPanel(),
                    SizedBox(height: 16),
                    GenotypicMatchingPanel(),
                    SizedBox(height: 16),
                    FederatedLearningPanel(),
                    SizedBox(height: 16),
                    RareBloodEscalationPanel(
                      hospitalName: 'İstanbul Şehir Hastanesi',
                    ),
                    SizedBox(height: 16),
                    IrdpRareNetworkPanel(
                      actorRole: 'ministry',
                      requestingHospital: 'Ulusal Komuta Merkezi',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('digital_twin_header_card')), findsOneWidget);
      expect(find.byKey(const Key('genotypic_patient_card')), findsOneWidget);
      expect(
        find.byKey(const Key('federated_learning_summary_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('rare_escalation_form_card')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('irdp_network_header_card')), findsOneWidget);
    });
  });
}
