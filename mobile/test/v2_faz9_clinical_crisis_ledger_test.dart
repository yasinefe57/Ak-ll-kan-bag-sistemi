import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:akilli_kan_bagisi/core/theme/app_theme.dart';
import 'package:akilli_kan_bagisi/features/donor/models/donor_models.dart';
import 'package:akilli_kan_bagisi/features/donor/services/digital_donor_form_service.dart';
import 'package:akilli_kan_bagisi/features/donor/services/donor_vital_trend_service.dart';
import 'package:akilli_kan_bagisi/features/donor/widgets/digital_donor_form_sheet.dart';
import 'package:akilli_kan_bagisi/features/donor/widgets/donor_vital_trend_card.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/models/hemovigilance_models.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/services/hemovigilance_ledger_service.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/services/isbt128_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/hospital_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/providers/hospital_provider.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/bedside_verification_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/component_calculator_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/widgets/component_calculator_card.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/ministry_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/lab_workload_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/crisis_simulator_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/donor_churn_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/live_transfer_tracker_card.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/what_if_crisis_simulator_card.dart';

void main() {
  group('Faz V2-9 — Klinik Güvenlik, Kriz Simülatörü ve Kriptografik Hemovijilans', () {
    test('Bedside Verification: çift barkod eşleşmesinde onay, uyuşmazlıkta blokaj döner', () {
      final order = HospitalBloodOrder(
        id: 'ord-t1',
        protocolNo: 'PRT-2026-8412',
        patientMaskedName: 'M*** K***',
        department: 'Acil Servis',
        bloodGroup: '0-',
        units: 2,
        isCritical: true,
        crossMatchStatus: CrossMatchStatus.compatible,
        createdAt: DateTime(2026, 12, 22),
        unitBarcode: 'ISBT-900412',
      );

      final validIsbt = Isbt128Service.generate(
        centerCode: '3401',
        collectedAt: DateTime(2026, 12, 20),
        sequence: 900412,
        bloodGroup: '0-',
      );

      final ok = BedsideVerificationService.verify(
        order: order,
        wristbandCode: 'PRT-2026-8412',
        bagBarcode: validIsbt.fullPayload,
      );
      expect(ok.isApproved, isTrue);

      final wrongGroupIsbt = Isbt128Service.generate(
        centerCode: '3401',
        collectedAt: DateTime(2026, 12, 20),
        sequence: 999999,
        bloodGroup: 'A+',
      );
      final blocked = BedsideVerificationService.verify(
        order: order,
        wristbandCode: 'PRT-2026-8412',
        bagBarcode: wrongGroupIsbt.fullPayload,
      );
      expect(blocked.isApproved, isFalse);
      expect(blocked.isBloodGroupMismatch, isTrue);
      expect(blocked.title, contains('DURDURUN'));
    });

    test('Kan Bileşeni İhtiyaç Hesaplayıcı: senaryoya göre ES, Trombosit ve TDP hesaplar', () {
      final trauma = ComponentCalculatorService.calculate(
        weightKg: 70,
        currentHb: 6.5,
        targetHb: 9.5,
        scenario: ClinicalScenario.acuteTrauma,
      );
      expect(trauma.erythrocyteUnits, greaterThanOrEqualTo(3));
      expect(trauma.plateletUnits, greaterThanOrEqualTo(1));
      expect(trauma.plasmaUnits, greaterThanOrEqualTo(2));

      final chronic = ComponentCalculatorService.calculate(
        weightKg: 70,
        currentHb: 7.5,
        targetHb: 9.5,
        scenario: ClinicalScenario.chronicAnemia,
      );
      expect(chronic.erythrocyteUnits, 2);
      expect(chronic.plateletUnits, 0);
      expect(chronic.plasmaUnits, 0);
    });

    test('Antikor & Geçmiş Reaksiyon Güvenlik Kilidi: uyumsuz ünitede Transfüzyona Hazır engellenir', () {
      final notifier = HospitalPortalNotifier();
      final conflictOrder = notifier.state.orders.firstWhere(
        (o) => o.hasAntibodyConflict,
      );

      expect(conflictOrder.conflictingAntigens, contains('Anti-Kell'));
      expect(conflictOrder.canMarkReadyForTransfusion, isFalse);

      final changed = notifier.updateCrossMatchStatus(
        conflictOrder.id,
        CrossMatchStatus.readyForTransfusion,
      );
      expect(changed, isFalse);
      final after = notifier.state.orders.firstWhere((o) => o.id == conflictOrder.id);
      expect(after.crossMatchStatus, isNot(CrossMatchStatus.readyForTransfusion));
    });

    test('"What-If" Ulusal Kriz Simülatörü: stok tükenme ve takviye planı üretir', () {
      const provinces = [
        ProvinceStockStatus(
          provinceName: 'İstanbul',
          region: 'Marmara',
          location: LatLng(41.0082, 28.9784),
          fillPercent: 28,
          criticalGroups: ['0-'],
          dailyDonations: 1400,
          activeHospitals: 68,
        ),
        ProvinceStockStatus(
          provinceName: 'Konya',
          region: 'İç Anadolu',
          location: LatLng(37.8746, 32.4932),
          fillPercent: 78,
          criticalGroups: [],
          dailyDonations: 265,
          activeHospitals: 14,
        ),
      ];

      final report = CrisisSimulatorService.simulate(
        provinces: provinces,
        scenario: CrisisScenarioType.majorEarthquake,
        donationDropPercent: 40,
      );

      expect(report.criticalProjections, isNotEmpty);
      expect(report.totalUnitDeficit, greaterThan(0));
      expect(report.reinforcementPlans, isNotEmpty);
      expect(report.reinforcementPlans.first.fromProvince, 'Konya');
      expect(report.reinforcementPlans.first.toProvince, 'İstanbul');
    });

    test('NAT / ELISA Bölge Laboratuvarı İş Yükü Dengeleme darboğaz yükünü aktarır', () {
      final notifier = LabWorkloadNotifier();
      final istBefore = notifier.state.firstWhere((l) => l.id == 'lab-ist');
      expect(istBefore.isBottleneck, isTrue);

      final res = notifier.rebalanceFrom('lab-ist');
      expect(res, isNotNull);
      expect(res!.movedSamples, greaterThan(0));

      final istAfter = notifier.state.firstWhere((l) => l.id == 'lab-ist');
      expect(istAfter.loadPercent, lessThan(istBefore.loadPercent));
      expect(istAfter.pendingSamples, lessThan(istBefore.pendingSamples));
    });

    test('Donör Hemoglobin Trend Analizi düşüş uyarısı ve AI Churn risk skoru üretir', () {
      final now = DateTime(2026, 12, 22);
      final readings = [
        DonorVitalReading(
          date: now.subtract(const Duration(days: 180)),
          hemoglobinGdL: 14.2,
          systolicMmHg: 120,
          diastolicMmHg: 78,
          pulseBpm: 72,
        ),
        DonorVitalReading(
          date: now.subtract(const Duration(days: 90)),
          hemoglobinGdL: 13.4,
          systolicMmHg: 118,
          diastolicMmHg: 76,
          pulseBpm: 74,
        ),
        DonorVitalReading(
          date: now,
          hemoglobinGdL: 12.5,
          systolicMmHg: 116,
          diastolicMmHg: 74,
          pulseBpm: 76,
        ),
      ];
      final trend = DonorVitalTrendAnalyzer.analyze(readings);
      expect(trend.hasDeclineWarning, isTrue);
      expect(trend.deltaHb, closeTo(-0.9, 0.01));

      final churn = DonorChurnEngine.evaluate(
        donorId: 'dnr-1',
        rawName: 'Ahmet Demir',
        bloodGroup: '0-',
        daysSinceLastDonation: 265,
        pastDonationsCount: 6,
      );
      expect(churn.maskedName, 'A*** D***');
      expect(churn.riskLevel, ChurnRiskLevel.high);
      expect(
        DonorChurnEngine.resolveDispatchWindow(DateTime(2026, 12, 22, 23, 30)),
        contains('Sessiz Saatler'),
      );
    });

    test('SHA-256 Hemovijilans Zinciri bütünlüğü doğrular ve kurcalamayı yakalar', () {
      final record = BloodJourneyRecord.fromDonation(
        DonationHistoryItem(
          id: 'don-9',
          hospitalName: 'Ankara Şehir Hastanesi',
          approximateArea: 'Çankaya',
          bloodGroup: '0-',
          donatedAt: DateTime(2026, 12, 18, 10, 0),
        ),
        donorName: 'Test Bağışçı',
        now: DateTime(2026, 12, 22, 12, 0),
      );

      final chain = HemovigilanceLedgerService.buildChain(record);
      expect(chain.length, 5);
      final valid = HemovigilanceLedgerService.verifyChain(chain);
      expect(valid.isValid, isTrue);
      expect(valid.verifiedBlockCount, 5);

      // Kurcalama simülasyonu
      final tampered = [
        chain[0],
        HemovigilanceBlock(
          index: chain[1].index,
          stageTitle: chain[1].stageTitle,
          timestamp: chain[1].timestamp,
          payload: 'DEĞİŞTİRİLMİŞ_VERİ',
          previousHash: chain[1].previousHash,
          hash: chain[1].hash,
        ),
        ...chain.sublist(2),
      ];
      final invalid = HemovigilanceLedgerService.verifyChain(tampered);
      expect(invalid.isValid, isFalse);
    });

    test('Dijital Donör Sorgulama Formu KVKK maskeli QR ve geçerli PDF üretir', () {
      final form = DigitalDonorFormSubmission.create(
        rawDonorName: 'Ayşe Yılmaz',
        bloodGroup: 'A+',
        noFeverOrInfection: true,
        noRecentAntibiotics: true,
        noRecentSurgeryOrTravel: true,
        kvkkConsentAccepted: true,
        now: DateTime(2026, 12, 22, 11, 15),
      );

      expect(form.maskedDonorName, 'A*** Y***');
      expect(form.isCleared, isTrue);
      expect(form.qrPayload, startsWith('AKB-FORM|'));

      final pdfBytes = DigitalDonorFormPdfBuilder.buildBytes(form);
      final pdfText = utf8.decode(pdfBytes);
      expect(pdfText, startsWith('%PDF-1.4'));
      expect(pdfText.trim(), endsWith('%%EOF'));
      expect(pdfText, contains('A*** Y***'));
    });

    testWidgets('Faz V2-9 Widget Testi: Hesaplayıcı, Simülatör, Vital Trend, Canlı Transfer ve Dijital Form', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const ComponentCalculatorCard(),
                    const WhatIfCrisisSimulatorCard(
                      provinces: [
                        ProvinceStockStatus(
                          provinceName: 'İstanbul',
                          region: 'Marmara',
                          location: LatLng(41.0082, 28.9784),
                          fillPercent: 28,
                          criticalGroups: ['0-'],
                          dailyDonations: 1400,
                          activeHospitals: 68,
                        ),
                      ],
                    ),
                    const LiveTransferTrackerCard(compact: true),
                    const DonorVitalTrendCard(),
                    Builder(
                      builder: (ctx) => ElevatedButton(
                        key: const Key('test_open_form'),
                        onPressed: () => showDigitalDonorFormSheet(
                          ctx,
                          donorName: 'Mehmet Öz',
                          bloodGroup: '0+',
                        ),
                        child: const Text('Form Aç'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('calc_res_es')), findsOneWidget);
      expect(find.byKey(const Key('what_if_summary_text')), findsOneWidget);
      expect(find.byKey(const Key('live_transfer_trf-1')), findsOneWidget);
      expect(find.byKey(const Key('donor_hb_trend_chart')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('test_open_form')));
      await tester.tap(find.byKey(const Key('test_open_form')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('donor_form_next_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('donor_form_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('donor_form_qr_box')), findsOneWidget);
    });
  });
}
