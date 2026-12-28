import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/constants/tr_provinces.dart';
import 'package:akilli_kan_bagisi/core/security/audit_log.dart';
import 'package:akilli_kan_bagisi/core/theme/app_theme.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/services/isbt128_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/hospital_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/presentation/hospital_portal_page.dart';
import 'package:akilli_kan_bagisi/features/hospital/providers/hospital_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/presentation/ministry_command_page.dart';
import 'package:akilli_kan_bagisi/features/ministry/presentation/ministry_stock_analytics_page.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/crisis_mode_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/ministry_provider.dart';

void main() {
  group('1. Hastane Portalı — Kontrollü Kan Bankası Stok Yönetimi', () {
    test(
      'recordStockMovement zorunlu alan doğrulaması yapar ve silinemez denetim izine ekler',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final notifier = container.read(hospitalPortalProvider.notifier);
        final initialZeroNeg = container
            .read(hospitalPortalProvider)
            .stocks
            .firstWhere((s) => s.bloodGroup == '0-')
            .availableUnits;
        final initialLogCount =
            container.read(hospitalPortalProvider).stockMovements.length;

        final din = Isbt128Service.generate(
          centerCode: '3401',
          collectedAt: DateTime.now(),
          sequence: 55102,
          bloodGroup: '0-',
        ).dinWithCheck;

        // SKT eksik giriş reddedilir
        expect(
          () => notifier.recordStockMovement(
            bloodGroup: '0-',
            type: StockMovementType.inbound,
            units: 2,
            doctorName: 'Uzm. Dr. Deniz Aydın',
            dinBarcode: din,
            inboundSource: StockInboundSource.kizilayShipment,
          ),
          throwsArgumentError,
        );

        // Geçerli Stok Girişi (Kabul)
        final inbound = notifier.recordStockMovement(
          bloodGroup: '0-',
          type: StockMovementType.inbound,
          units: 2,
          doctorName: 'Uzm. Dr. Deniz Aydın',
          dinBarcode: din,
          inboundSource: StockInboundSource.kizilayShipment,
          expiryDate: DateTime.now().add(const Duration(days: 35)),
        );
        expect(inbound.isInbound, isTrue);
        expect(inbound.dinBarcode, din);
        expect(inbound.justification, contains('Kızılay Sevkiyatı'));

        final afterInbound = container
            .read(hospitalPortalProvider)
            .stocks
            .firstWhere((s) => s.bloodGroup == '0-')
            .availableUnits;
        expect(afterInbound, initialZeroNeg + 2);
        expect(
          container.read(hospitalPortalProvider).stockMovements.length,
          initialLogCount + 1,
        );

        // Hasta Transfüzyonu çıkışında Protokol No zorunludur
        expect(
          () => notifier.recordStockMovement(
            bloodGroup: '0-',
            type: StockMovementType.outbound,
            units: 1,
            doctorName: 'Uzm. Dr. Deniz Aydın',
            dinBarcode: din,
            outboundReason: StockOutboundReason.patientTransfusion,
            patientProtocolNo: '',
          ),
          throwsArgumentError,
        );

        // Geçerli Hasta Transfüzyonu çıkışı
        final outbound = notifier.recordStockMovement(
          bloodGroup: '0-',
          type: StockMovementType.outbound,
          units: 1,
          doctorName: 'Uzm. Dr. Deniz Aydın',
          dinBarcode: din,
          outboundReason: StockOutboundReason.patientTransfusion,
          patientProtocolNo: 'PRT-2026-9910',
        );
        expect(outbound.isInbound, isFalse);
        expect(outbound.justification, contains('PRT-2026-9910'));

        final afterOutbound = container
            .read(hospitalPortalProvider)
            .stocks
            .firstWhere((s) => s.bloodGroup == '0-')
            .availableUnits;
        expect(afterOutbound, initialZeroNeg + 1);
      },
    );

    testWidgets(
      'Kartlarda doğrudan + butonu yoktur; modal üzerinden kontrollü giriş yapılınca stok ve denetim izi güncellenir',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: HospitalPortalPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Doğrudan "+" artırma butonu stok kartlarından kaldırılmış olmalı
        expect(find.byTooltip('1 Ünite Ekle'), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const Key('hospital_stock_card_0-')),
            matching: find.byIcon(Icons.add_circle_outline),
          ),
          findsNothing,
        );

        // "Stok Hareketi Kaydet" butonu ve "Son Stok Hareketleri" denetim izi kartı görünür
        expect(
          find.byKey(const Key('hospital_record_stock_movement_btn')),
          findsOneWidget,
        );
        expect(
          find.text('Son Stok Hareketleri (Denetim İzi / Audit Log)'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hospital_stock_movements_audit_card')),
          findsOneWidget,
        );

        // 0- kartına tıkla -> kontrollü modal açılsın
        final zeroNegCard = find.byKey(const Key('hospital_stock_card_0-'));
        await tester.ensureVisible(zeroNegCard);
        await tester.tap(zeroNegCard);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hospital_stock_movement_modal')),
          findsOneWidget,
        );

        // DIN barkodu olmadan onaylamaya çalışınca hata uyarısı verilmeli
        final confirmBtn = find.byKey(const Key('stock_modal_confirm_btn'));
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('stock_modal_error_banner')),
          findsOneWidget,
        );

        // Otomatik ISBT 128 DIN üret (aynı zamanda SKT de dolar)
        final genBtn = find.byKey(const Key('stock_modal_generate_din_btn'));
        await tester.ensureVisible(genBtn);
        await tester.tap(genBtn);
        await tester.pumpAndSettle();

        // Onayla ve kaydet
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();

        // Stok 4 -> 5 olmuş olmalı ve auditLogProvider'a işlenmiş olmalı
        final updatedZeroNeg = container
            .read(hospitalPortalProvider)
            .stocks
            .firstWhere((s) => s.bloodGroup == '0-')
            .availableUnits;
        expect(updatedZeroNeg, 5);
        expect(
          container
              .read(auditLogProvider)
              .any((e) => e.action == AuditAction.stockInboundRecorded),
          isTrue,
        );
      },
    );
  });

  group('2. Ulusal Komuta Portalı — Ulusal Kriz Masası & Bölgeler Arası Sevkiyat', () {
    test('7 bölge önerileri, sevkiyat emri ve afet kırmızı alarm mobilizasyonu çalışır', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final initial = container.read(ministryCommandProvider);
      final regions =
          initial.dispatchRecommendations.map((r) => r.region).toSet();
      for (final r in kTurkeySevenRegions) {
        expect(regions, contains(r));
      }

      final initialShipmentCount = initial.activeColdChainShipments.length;
      final firstRec = initial.dispatchRecommendations.first;
      final dispatched = container
          .read(ministryCommandProvider.notifier)
          .dispatchRegionalRecommendation(firstRec.id);
      expect(dispatched, isNotNull);

      final afterDispatch = container.read(ministryCommandProvider);
      expect(
        afterDispatch.activeColdChainShipments.length,
        initialShipmentCount + 1,
      );
      expect(
        afterDispatch.dispatchRecommendations
            .firstWhere((r) => r.id == firstRec.id)
            .dispatched,
        isTrue,
      );

      // Afet / Kırmızı Alarm mobilizasyonu komşu illerden sevkiyat oluşturur
      final mob = container
          .read(ministryCommandProvider.notifier)
          .triggerDisasterRedAlertMobilization('İstanbul');
      expect(mob.targetProvince, 'İstanbul');
      expect(mob.mobilizedProvinces, isNotEmpty);
      expect(mob.totalMobilizedUnits, greaterThan(0));
      expect(
        container.read(ministryCommandProvider).activeColdChainShipments.length,
        initialShipmentCount + 1 + mob.mobilizedProvinces.length,
      );
    });

    testWidgets(
      'Ulusal Komuta ana sayfasında Federe AI kaldırılmış, Kriz Masası & Sevkiyat aktiftir; Stok & AI sayfasında pasif rozet vardır',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: MinistryCommandPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Federe Learning bölümü ve çipi Ulusal Komuta ana sayfasında olmamalı
        expect(
          find.text('Sıfır Veri Paylaşımlı AI (Federated Learning)'),
          findsNothing,
        );
        expect(
          find.byKey(const Key('ministry_mode_federatedLearning')),
          findsNothing,
        );

        // Ulusal Kriz Masası & Bölgeler Arası Kan Sevkiyatı görünür
        expect(
          find.byKey(const Key('national_crisis_dispatch_panel')),
          findsOneWidget,
        );
        expect(
          find.text('Ulusal Kriz Masası & Bölgeler Arası Kan Sevkiyatı'),
          findsOneWidget,
        );
        expect(find.text('Acil Sevkiyat Önerisi (7 Bölge)'), findsOneWidget);
        expect(
          find.text('Afet / Kırmızı Alarm Modu (Simülasyon)'),
          findsOneWidget,
        );
        expect(find.text('Aktif Soğuk Zincir Sevkiyatları'), findsOneWidget);

        // Soğuk zincir normal ve uyarı rozetleri görünür
        expect(find.textContaining('+4.1°C • Normal'), findsOneWidget);
        expect(find.textContaining('+6.4°C • Uyarı'), findsOneWidget);

        // Sevkiyat Emri Ver butonuna tıkla
        final dispatchBtn =
            find.byKey(const Key('dispatch_order_btn_rec-marmara'));
        await tester.ensureVisible(dispatchBtn);
        await tester.tap(dispatchBtn);
        await tester.pumpAndSettle();
        expect(find.text('Sevkiyat Emri Verildi'), findsOneWidget);

        // Afet / Kırmızı Alarm simülasyonunu başlat
        final disasterBtn =
            find.byKey(const Key('disaster_red_alert_start_btn'));
        await tester.ensureVisible(disasterBtn);
        await tester.tap(disasterBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('disaster_active_summary_banner')),
          findsOneWidget,
        );
        expect(container.read(crisisModeProvider).isActive, isTrue);

        // Ulusal Stok & AI Tahmin sayfasının en altında tek satırlık pasif rozet var
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(body: MinistryStockAnalyticsPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('ministry_stock_federated_kvkk_badge')),
          findsOneWidget,
        );
        expect(
          find.text('KVKK & Federe AI Koruması Aktif'),
          findsOneWidget,
        );
      },
    );
  });
}
