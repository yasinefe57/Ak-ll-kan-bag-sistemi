import 'dart:convert';

import 'package:akilli_kan_bagisi/core/widgets/data_sovereignty_badge.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/providers/blood_bank_provider.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/hemovigilance_reaction_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/medula_sut_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/widgets/medula_billing_card.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/ministry_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/asos_afad_bridge_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/epidemiology_radar_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/roi_economy_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/asos_afad_bridge_card.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/epidemiology_radar_card.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/executive_dashboard_view.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/roi_economy_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  group('Faz V2-10 Birim Testleri', () {
    test('ROI & Fire Tasarrufu hesaplama ve TL formatlama', () {
      final national = RoiEconomyService.computeSummary();
      final hospital = RoiEconomyService.computeSummary(
        isHospitalScope: true,
        hospitalName: 'Ankara Şehir Hastanesi',
      );

      expect(national.totalSavedUnits, greaterThan(hospital.totalSavedUnits));
      expect(national.annualSavedTl,
          equals(national.totalSavedUnits * RoiEconomyService.defaultUnitCostTl));
      expect(national.monthlyTrend.length, 6);
      expect(RoiEconomyService.formatTl(17272500), '17.272.500 TL');
    });

    test('SGK / MEDULA SUT Kodu eşleştirme ve faturalandırma özeti', () {
      final billing = MedulaSutService.buildMonthlySummary(readyOrderCount: 3);
      expect(billing.items.length, 4);
      expect(billing.items.any((i) => i.sutCode == '704.900'), isTrue);
      expect(billing.items.any((i) => i.sutCode == '704.920'), isTrue);
      expect(billing.totalUnits, greaterThan(0));
      expect(billing.totalCostTl, greaterThan(0));
    });

    test('MHRS Randevu Senkronizasyonu kodu üretimi', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final aptWithMhrs =
          container.read(bloodBankProvider.notifier).bookAppointment(
                centerName: 'Kızılay Çankaya Kan Merkezi',
                approximateArea: 'Çankaya, Ankara',
                date: DateTime(2026, 12, 24),
                timeSlot: '11:00',
                bloodGroup: '0-',
                syncWithMhrs: true,
              );

      final aptWithoutMhrs =
          container.read(bloodBankProvider.notifier).bookAppointment(
                centerName: 'Kızılay Çankaya Kan Merkezi',
                approximateArea: 'Çankaya, Ankara',
                date: DateTime(2026, 12, 25),
                timeSlot: '13:30',
                bloodGroup: '0-',
                syncWithMhrs: false,
              );

      expect(aptWithMhrs.mhrsCode, isNotNull);
      expect(aptWithMhrs.mhrsCode, startsWith('MHRS-KB-'));
      expect(aptWithoutMhrs.mhrsCode, isNull);
    });

    test('112 ASOS & AFAD vaka tetiklemede O Rh- ön hazırlık istemi ve stok ayırma',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(asosAfadBridgeProvider.notifier);
      final order = notifier.triggerIncident(
        type: AsosAfadIncidentType.majorTrafficAccident,
      );

      expect(order.bloodGroup, '0-');
      expect(order.unitsRequested, greaterThanOrEqualTo(6));
      expect(order.status, AsosPreAlertStatus.pendingHospital);
      expect(container.read(asosAfadBridgeProvider).pendingCount, 1);

      notifier.reserveStockForOrder(order.id);
      expect(container.read(asosAfadBridgeProvider).pendingCount, 0);
      expect(
        container.read(asosAfadBridgeProvider).orders.first.status,
        AsosPreAlertStatus.stockReserved,
      );
    });

    test('Epidemiyolojik Erken Uyarı Radarı eşik tespiti ve KVKK anonimlik',
        () {
      final normal = EpidemiologyRadarService.evaluate(simulateSpike: false);
      final spiked = EpidemiologyRadarService.evaluate(simulateSpike: true);

      expect(normal, isNotEmpty);
      expect(
        spiked.any((e) => e.riskLevel == EpidemiologyRiskLevel.earlyWarning),
        isTrue,
      );
      expect(
        spiked.first.currentRatePercent,
        greaterThan(normal.first.currentRatePercent),
      );
    });

    test('Ulusal Hemovijilans Reaksiyon Bildirimi KVKK maskeleme ve PDF üretimi',
        () {
      final report = TransfusionReactionReport.create(
        hospitalName: 'Ankara Şehir Hastanesi',
        patientFullName: 'Ahmet Yılmaz',
        protocolNo: 'PRT-2026-9912',
        isbtUnitCode: '=G123426004812',
        bloodGroup: 'A+',
        reactionType: TransfusionReactionType.febrileNonHemolytic,
        severity: ReactionSeverity.moderate,
        clinicalAction: 'Transfüzyon durduruldu ve numune alındı.',
      );

      expect(report.reportCode, startsWith('HMV-'));
      expect(report.patientMaskedName, isNot(contains('Ahmet Yılmaz')));
      expect(report.patientMaskedName, contains('*'));

      final pdfBytes = HemovigilanceReactionPdfBuilder.buildBytes(report);
      final pdfText = ascii.decode(pdfBytes, allowInvalid: true);
      expect(pdfText, startsWith('%PDF-1.4'));
      expect(pdfText, contains('ULUSAL HEMOVIJILANS REHBERI'));
      expect(pdfText, contains('%%EOF'));
    });
  });

  group('Faz V2-10 Widget Testleri', () {
    testWidgets('ROI, MEDULA, ASOS, Epidemiyoloji, Veri Egemenliği ve Executive View render edilir',
        (tester) async {
      final roi = RoiEconomyService.computeSummary();
      final medula = MedulaSutService.buildMonthlySummary();
      const provinces = [
        ProvinceStockStatus(
          provinceName: 'İstanbul',
          region: 'Marmara',
          location: LatLng(41.0, 28.9),
          fillPercent: 26,
          criticalGroups: ['0-'],
          dailyDonations: 1200,
          activeHospitals: 60,
        ),
        ProvinceStockStatus(
          provinceName: 'Ankara',
          region: 'İç Anadolu',
          location: LatLng(39.9, 32.8),
          fillPercent: 62,
          criticalGroups: [],
          dailyDonations: 780,
          activeHospitals: 38,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    RoiEconomyCard(summary: roi),
                    MedulaBillingCard(summary: medula),
                    const AsosAfadBridgeCard(isHospitalPortal: false),
                    const EpidemiologyRadarCard(),
                    ExecutiveDashboardView(
                      provinces: provinces,
                      roiSummary: roi,
                    ),
                    const DataSovereigntyBadge(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('roi_economy_card')), findsOneWidget);
      expect(find.byKey(const Key('medula_billing_card')), findsOneWidget);
      expect(find.byKey(const Key('ministry_asos_bridge_card')), findsOneWidget);
      expect(find.byKey(const Key('epidemiology_radar_card')), findsOneWidget);
      expect(find.byKey(const Key('executive_dashboard_view')), findsOneWidget);
      expect(find.byKey(const Key('data_sovereignty_badge')), findsWidgets);

      // 112 Büyük Kaza Simüle Et butonu çalışır
      final accidentBtn = find.byKey(const Key('asos_trigger_accident_btn'));
      await tester.ensureVisible(accidentBtn);
      await tester.pumpAndSettle();
      await tester.tap(accidentBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('ASOS-112-'), findsOneWidget);

      // Epidemiyoloji artış simülasyonu çalışır
      final spikeBtn = find.byKey(const Key('epi_simulate_spike_btn'));
      await tester.ensureVisible(spikeBtn);
      await tester.pumpAndSettle();
      await tester.tap(spikeBtn);
      await tester.pumpAndSettle();
      expect(find.text('Normal Eşiklere Dön'), findsOneWidget);
    });
  });
}
