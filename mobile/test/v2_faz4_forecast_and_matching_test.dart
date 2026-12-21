import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/theme/app_theme.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/models/blood_bank_models.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/providers/blood_bank_provider.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/services/stock_forecast_service.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/widgets/stock_forecast_chart.dart';
import 'package:akilli_kan_bagisi/features/eligibility/models/donation_types.dart';
import 'package:akilli_kan_bagisi/features/request/models/blood_request_model.dart';
import 'package:akilli_kan_bagisi/features/request/services/smart_matching_service.dart';
import 'package:akilli_kan_bagisi/features/request/widgets/smart_matching_preview_card.dart';

void main() {
  group('Faz V2-4: 7–14 Günlük Stok Tükenme Tahmini Servisi', () {
    test('7 ve 14 günlük projeksiyon doğru sayıda nokta ve düşüş eğilimi üretir',
        () {
      const stock = BloodStockItem(
        bloodGroup: 'AB-',
        fillPercent: 35,
        dailyNeedUnits: 12,
        note: 'Test',
      );

      final f7 = StockForecastService.forecastForStock(
        stock,
        horizonDays: 7,
        region: StockForecastRegion.marmara,
        season: StockForecastSeason.winterOutbreak,
      );
      final f14 = StockForecastService.forecastForStock(
        stock,
        horizonDays: 14,
        region: StockForecastRegion.marmara,
        season: StockForecastSeason.winterOutbreak,
      );

      expect(f7.points.length, 8); // 0..7
      expect(f14.points.length, 15); // 0..14
      expect(f7.endFillPercent, lessThan(stock.fillPercent.toDouble()));
      expect(f14.endFillPercent, lessThanOrEqualTo(f7.endFillPercent));
      expect(f7.daysUntilCritical, isNotNull);
      expect(f7.daysUntilCritical!, greaterThan(0));
      expect(f7.isCriticalAlert, isTrue);
    });

    test('Halihazırda kritik olan stok (0- %18) 0. günde uyarı verir', () {
      final stocks = BloodBankNotifier().state.stocks;
      final forecasts = StockForecastService.forecastAll(
        stocks,
        horizonDays: 14,
      );
      final zeroNeg = forecasts.firstWhere((f) => f.bloodGroup == '0-');
      expect(zeroNeg.daysUntilCritical, 0);
      expect(zeroNeg.isCriticalAlert, isTrue);

      final alerts = StockForecastService.criticalAlerts(forecasts);
      expect(alerts, isNotEmpty);
      expect(alerts.first.daysUntilCritical, 0);
    });

    test('Yüksek mevsimsel katsayı (Ramazan/Bayram) daha hızlı tükenme öngörür',
        () {
      const stock = BloodStockItem(
        bloodGroup: '0+',
        fillPercent: 50,
        dailyNeedUnits: 70,
        note: 'Test',
      );
      final standard = StockForecastService.forecastForStock(
        stock,
        horizonDays: 14,
        season: StockForecastSeason.standard,
      );
      final ramadan = StockForecastService.forecastForStock(
        stock,
        horizonDays: 14,
        season: StockForecastSeason.ramadanHoliday,
      );

      expect(
        ramadan.dailyNetDrainPercent,
        greaterThan(standard.dailyNetDrainPercent),
      );
      expect(ramadan.endFillPercent, lessThan(standard.endFillPercent));
    });
  });

  group('Faz V2-4: Akıllı Donör Eşleştirme ve Kademeli Dalga Motoru', () {
    test('Uygun olmayan donörleri eler, 1. ve 2. dalgaya doğru dağıtır', () {
      final plan = SmartMatchingService.buildWavePlan(
        targetBloodGroup: '0-',
        urgency: RequestUrgency.critical,
      );

      // 0- yalnızca 0- alabilir, dn-112 bekleme süresinde olduğu için elenir
      expect(plan.excludedIneligibleCount, greaterThanOrEqualTo(1));
      expect(plan.wave1Donors, isNotEmpty);
      expect(plan.wave2Donors, isNotEmpty);

      for (final d in plan.wave1Donors) {
        expect(d.candidate.distanceKm, lessThanOrEqualTo(5.0));
        expect(d.candidate.bloodGroup, '0-');
        expect(d.wave, MatchWave.wave1);
      }
      for (final d in plan.wave2Donors) {
        expect(d.candidate.distanceKm, greaterThan(5.0));
        expect(d.candidate.distanceKm, lessThanOrEqualTo(15.0));
        expect(d.wave, MatchWave.wave2);
      }

      // 1. dalga skor azalan sırada olmalı
      for (var i = 1; i < plan.wave1Donors.length; i++) {
        expect(
          plan.wave1Donors[i - 1].totalScore,
          greaterThanOrEqualTo(plan.wave1Donors[i].totalScore),
        );
      }
    });

    test('Bildirim yorgunluğu yüksek donör daha düşük skor alır', () {
      const freshDonor = SmartDonorCandidate(
        id: 'fresh',
        maskedName: 'A*** B***',
        bloodGroup: 'A+',
        distanceKm: 2.0,
        estimatedMinutes: 8,
        isMedicallyEligible: true,
        cooldownRemainingDays: 0,
        callsLast7Days: 0,
        responseRate: 0.90,
      );
      const fatiguedDonor = SmartDonorCandidate(
        id: 'fatigued',
        maskedName: 'C*** D***',
        bloodGroup: 'A+',
        distanceKm: 2.0,
        estimatedMinutes: 8,
        isMedicallyEligible: true,
        cooldownRemainingDays: 0,
        callsLast7Days: 4,
        responseRate: 0.90,
      );

      final plan = SmartMatchingService.buildWavePlan(
        targetBloodGroup: 'A+',
        urgency: RequestUrgency.urgent,
        candidates: const [fatiguedDonor, freshDonor],
      );

      expect(plan.wave1Donors.length, 2);
      expect(plan.wave1Donors.first.candidate.id, 'fresh');
      expect(
        plan.wave1Donors.first.totalScore,
        greaterThan(plan.wave1Donors.last.totalScore),
      );
    });

    test('Nadir alt grup tam uyumu ek puan kazandırır', () {
      const rareMatch = SmartDonorCandidate(
        id: 'rare',
        maskedName: 'K*** L***',
        bloodGroup: '0-',
        distanceKm: 3.0,
        estimatedMinutes: 10,
        isMedicallyEligible: true,
        cooldownRemainingDays: 0,
        callsLast7Days: 0,
        responseRate: 0.90,
        rareSubgroup: RareBloodSubgroup.kellNeg,
      );
      const standardDonor = SmartDonorCandidate(
        id: 'std',
        maskedName: 'M*** N***',
        bloodGroup: '0-',
        distanceKm: 3.0,
        estimatedMinutes: 10,
        isMedicallyEligible: true,
        cooldownRemainingDays: 0,
        callsLast7Days: 0,
        responseRate: 0.90,
      );

      final plan = SmartMatchingService.buildWavePlan(
        targetBloodGroup: '0-',
        urgency: RequestUrgency.critical,
        requiredRareSubgroup: RareBloodSubgroup.kellNeg,
        candidates: const [standardDonor, rareMatch],
      );

      expect(plan.wave1Donors.first.candidate.id, 'rare');
      expect(plan.wave1Donors.first.isRareSubgroupMatch, isTrue);
      expect(
        plan.wave1Donors.first.totalScore,
        greaterThan(plan.wave1Donors.last.totalScore),
      );
    });
  });

  group('Faz V2-4: Widget Doğrulamaları', () {
    testWidgets('StockForecastSection 7G/14G geçişi ve uyarıları render eder',
        (tester) async {
      final stocks = BloodBankNotifier().state.stocks;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: StockForecastSection(stocks: stocks),
            ),
          ),
        ),
      );

      expect(find.text('AI Stok Tükenme Tahmini'), findsOneWidget);
      expect(find.text('7G'), findsOneWidget);
      expect(find.text('14G'), findsOneWidget);
      expect(find.byType(StockForecastLineChart), findsOneWidget);

      await tester.tap(find.text('14G'));
      await tester.pumpAndSettle();
      expect(find.textContaining('14. gün öngörüsü'), findsOneWidget);
    });

    testWidgets(
        'SmartMatchingPreviewCard 1. dalgayı gösterir ve 2. dalgayı simüle eder',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SmartMatchingPreviewCard(
                bloodGroup: '0-',
                urgency: RequestUrgency.critical,
                unitsNeeded: 2,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Akıllı Donör Eşleştirme & Dalga Planı'), findsOneWidget);
      expect(find.textContaining('A*** Y***'), findsOneWidget);

      final simBtn = find.textContaining('2. Dalgayı Simüle Et');
      expect(simBtn, findsOneWidget);
      await tester.tap(simBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('K*** B***'), findsOneWidget);
      expect(find.text('2. Dalga Önizlemesini Gizle'), findsOneWidget);
    });
  });
}
