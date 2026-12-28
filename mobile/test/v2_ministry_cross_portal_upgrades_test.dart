import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/features/hospital/models/lookback_recall_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/lookback_recall_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/widgets/lookback_recall_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/digital_twin_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/disaster_recovery_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/ministry_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/system_health_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/lab_workload_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/ministry_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/system_health_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/digital_twin_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/disaster_recovery_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/donor_churn_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/federated_learning_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/digital_twin_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/disaster_recovery_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/donor_churn_card.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/federated_learning_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/lab_workload_card.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/live_transfer_tracker_card.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/system_health_panel.dart';
import 'package:akilli_kan_bagisi/features/notifications/providers/notification_provider.dart';

void main() {
  group('1. Afet & Kriz Anı Operasyon Sürekliliği (DR)', () {
    test('Adım adım failover tatbikatı DC-01 devre dışı bırakır, operasyon adımlarını günlüğe yazar ve normale döner', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(disasterRecoveryProvider.notifier);
      final rec = await notifier.startStepByStepFailoverDrill(
        actorName: 'Bakanlık Yetkilisi',
        actorRole: 'ministry',
        stepDelay: Duration.zero,
      );

      expect(rec, isNotNull);
      final afterDrill = container.read(disasterRecoveryProvider);
      expect(afterDrill.isFailoverMode, isTrue);
      expect(afterDrill.hospitalsInLiteFallback, isTrue);
      expect(afterDrill.shipmentsRerouted, isTrue);
      expect(afterDrill.emergencyQueueSynced, isTrue);

      final dc01 = afterDrill.nodes.firstWhere((n) => n.id == 'dc-ankara');
      final dc02 =
          afterDrill.nodes.firstWhere((n) => n.id == 'dc-istanbul-izmir');
      expect(dc01.health, DataCenterHealth.offline);
      expect(dc02.role, DataCenterRole.primary);
      expect(dc02.health, DataCenterHealth.failoverActive);
      expect(afterDrill.continuityLogs.length, greaterThanOrEqualTo(4));

      notifier.restoreNormalOperation(
        actorName: 'Bakanlık Yetkilisi',
        actorRole: 'ministry',
      );
      final restored = container.read(disasterRecoveryProvider);
      expect(restored.isFailoverMode, isFalse);
      expect(
        restored.nodes.firstWhere((n) => n.id == 'dc-ankara').health,
        DataCenterHealth.healthy,
      );
      expect(restored.continuityLogs.first.isRecovery, isTrue);
    });

    testWidgets('DisasterRecoveryPanel başlık ve Normal Operasyona Dön akışı', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: DisasterRecoveryPanel(
                  actorRole: 'ministry',
                  actorName: 'Dr. Ali Yılmaz',
                ),
              ),
            ),
          ),
        ),
      );

      expect(
        find.text('Afet & Kriz Anı Operasyon Sürekliliği (DR)'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dr_failover_drill_btn')), findsOneWidget);
      expect(find.byKey(const Key('dr_restore_normal_btn')), findsNothing);
    });
  });

  group('2. Bölge Laboratuvar Yük Dengeleme & Toplu AI Donör Geri Kazanım', () {
    test('Yük dengeleme yoğun (%80+) laboratuvarlardan düşük yoğunluklulara numune aktarır ve bekleme süresini azaltır', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final beforeIst = container
          .read(labWorkloadProvider)
          .firstWhere((l) => l.id == 'lab-ist');
      final res =
          container.read(labWorkloadProvider.notifier).rebalanceFrom('lab-ist');

      expect(res, isNotNull);
      expect(res!.movedSamples, greaterThan(0));
      expect(res.avgWaitReductionMinutes, greaterThan(0));
      expect(res.summaryMessage, contains('ortalama bekleme süresi'));

      final afterIst = container
          .read(labWorkloadProvider)
          .firstWhere((l) => l.id == 'lab-ist');
      expect(afterIst.pendingSamples, lessThan(beforeIst.pendingSamples));
      expect(afterIst.loadPercent, lessThan(beforeIst.loadPercent));
    });

    testWidgets('LabWorkloadCard ve DonorChurnCard toplu kampanya etkileşimi', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    LabWorkloadCard(),
                    DonorChurnCard(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('lab_balance_all_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lab_balance_feedback_banner')), findsOneWidget);

      final launchBtn = find.byKey(const Key('churn_launch_cmp-marmara-0neg'));
      await tester.ensureVisible(launchBtn);
      await tester.tap(launchBtn);
      await tester.pumpAndSettle();
      expect(find.text('Aktif / Gönderildi'), findsWidgets);
    });
  });

  group('3. Acil Talepler — İller Arası Transfer Planlama & Stok Düşümü', () {
    test('En yakın 3 yeterli BKM önerilir ve transfer onaylandığında kaynak il stoğu düşer', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(ministryCommandProvider.notifier);
      final suggestions = notifier.suggestTransferSources(
        targetProvince: 'İstanbul',
        unitsNeeded: 4,
        limit: 3,
      );
      expect(suggestions.length, 3);

      final chosen = suggestions.first;
      final roadMin = chosen.estimatedMinutes(TransferTransportMode.coldChainRoad);
      final airMin = chosen.estimatedMinutes(TransferTransportMode.airAmbulance);
      expect(airMin, lessThan(roadMin));

      final beforeUnits = container
          .read(ministryCommandProvider)
          .provinces
          .firstWhere((p) => p.provinceName == chosen.provinceName)
          .availableUnits;

      notifier.startIntercityTransfer(
        fromProvince: chosen.provinceName,
        toProvince: 'İstanbul',
        bloodGroup: '0-',
        units: 4,
        transportMode: TransferTransportMode.airAmbulance,
      );

      final afterUnits = container
          .read(ministryCommandProvider)
          .provinces
          .firstWhere((p) => p.provinceName == chosen.provinceName)
          .availableUnits;
      expect(afterUnits, beforeUnits - 4);
    });
  });

  group('4. Lookback / Recall — Donör Karantinası & Portallar Arası Senkronizasyon', () {
    test('Donör askıya alındığında üniteler karantinaya alınır ve activeDonorDeferralProvider güncellenir', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(activeDonorDeferralProvider), isNull);

      final res = container.read(lookbackRecallProvider.notifier).deferDonor(
            caseId: 'LBK-2026-014',
            type: DonorDeferralType.permanent,
            reason: 'HBV Pozitifliği',
            actorName: 'Dr. Ayşe Kaya',
            quarantineAllUnits: true,
          );

      expect(res, isNotNull);
      expect(res!.record.isPermanent, isTrue);
      expect(res.quarantinedUnitsCount, greaterThan(0));

      final synced = container.read(activeDonorDeferralProvider);
      expect(synced, isNotNull);
      expect(synced!.isPermanent, isTrue);

      final updatedCase = container
          .read(lookbackRecallProvider)
          .firstWhere((c) => c.caseId == 'LBK-2026-014');
      expect(updatedCase.isDonorDeferred, isTrue);
      expect(updatedCase.inStockCount, 0);
      expect(updatedCase.transferredCount, 0);
    });

    testWidgets('LookbackRecallPanel donör engelleme butonunu gösterir', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: LookbackRecallPanel(
                  actorRole: 'ministry',
                  actorName: 'Bakanlık Uzmanı',
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('lookback_defer_donor_btn')), findsOneWidget);
    });
  });

  group('5. Sistem Sağlığı (DevOps) — Kaos Simülasyonu & Modül Fallback', () {
    test('Kesinti testi Incident Log yazar ve IoT kesintisinde bildirim alarmı oluşturur', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final healthNotifier = container.read(systemHealthProvider.notifier);

      // e-Nabız kesinti testi
      healthNotifier.toggleIncidentSimulation('enabiz');
      expect(container.read(isEnabizOutageProvider), isTrue);
      expect(container.read(systemIncidentLogProvider), isNotEmpty);

      // IoT önce degraded -> online -> outage
      healthNotifier.toggleIncidentSimulation('iot_cold_chain'); // -> online
      healthNotifier.toggleIncidentSimulation('iot_cold_chain'); // -> outage
      expect(container.read(isIotColdChainOutageProvider), isTrue);

      final notifs = container.read(notificationCenterProvider).items;
      expect(
        notifs.any((n) => n.hospitalName.contains('IoT sıcaklık verisi alınamıyor')),
        isTrue,
      );
    });

    testWidgets('SystemHealthPanel Incident Log ve LiveTransferTrackerCard IoT uyarısı', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // IoT kesintisini tetikle (degraded -> online -> outage)
      container.read(systemHealthProvider.notifier).toggleIncidentSimulation('iot_cold_chain');
      container.read(systemHealthProvider.notifier).toggleIncidentSimulation('iot_cold_chain');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    SystemHealthPanel(),
                    LiveTransferTrackerCard(compact: true),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('system_health_incident_log')), findsOneWidget);
      expect(
        find.byKey(const Key('iot_outage_manual_coldchain_banner')),
        findsOneWidget,
      );
    });
  });

  group('6. Dijital İkiz — Canlı Topoloji & What-If Kriz Senaryoları', () {
    test('Kriz senaryosu değişimi darboğazları ve ETA değerlerini günceller; emir onayı Sevkiyatta yapar', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(digitalTwinProvider.notifier);
      final normalSnap = container.read(digitalTwinProvider);

      notifier.setScenario(DigitalTwinScenario.winterStorm);
      final stormSnap = container.read(digitalTwinProvider);
      expect(stormSnap.scenario, DigitalTwinScenario.winterStorm);
      expect(
        stormSnap.orders.first.etaHours,
        greaterThan(normalSnap.orders.first.etaHours),
      );

      final firstOrder = stormSnap.orders.first;
      notifier.approveOrder(firstOrder.id);
      final afterApprove = container.read(digitalTwinProvider);
      final approved =
          afterApprove.orders.firstWhere((o) => o.id == firstOrder.id);
      expect(approved.status, AutonomousOrderStatus.approved);
      expect(approved.status.label, 'Sevkiyatta');
    });

    testWidgets('DigitalTwinPanel senaryo seçicisi render olur', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: DigitalTwinPanel()),
            ),
          ),
        ),
      );
      expect(
        find.byKey(const Key('twin_scenario_holidaySurge')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('twin_scenario_winterStorm')),
        findsOneWidget,
      );
    });
  });

  group('7. Federe AI — 3 Aşamalı Tur, Doğruluk Grafiği & Düğüm Toggle', () {
    test('Hariç tutulan hastane turda pasif kalır ve küresel doğruluk geçmişi büyür', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(federatedLearningProvider.notifier);
      final before = container.read(federatedLearningProvider);
      final excludedBeforeAcc = before.nodes
          .firstWhere((n) => n.id == 'fl-ada-sehir')
          .localAccuracyPercent;

      notifier.toggleNodeInclusion('fl-ada-sehir', false);
      expect(container.read(federatedLearningProvider).includedNodeCount, 3);

      final ok = await notifier.runAnimatedTrainingRound(
        stageDelay: Duration.zero,
      );
      expect(ok, isTrue);

      final after = container.read(federatedLearningProvider);
      expect(after.currentRound, before.currentRound + 1);
      expect(after.accuracyHistory.length, before.accuracyHistory.length + 1);
      expect(
        after.nodes
            .firstWhere((n) => n.id == 'fl-ada-sehir')
            .localAccuracyPercent,
        excludedBeforeAcc,
      );
    });

    testWidgets('FederatedLearningPanel doğruluk grafiği ve Tura Dahil toggle render olur', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: FederatedLearningPanel()),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('federated_accuracy_chart')), findsOneWidget);
      expect(find.byKey(const Key('fl_toggle_fl-ank-bilkent')), findsOneWidget);
    });
  });
}
