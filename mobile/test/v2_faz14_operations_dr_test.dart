import 'package:akilli_kan_bagisi/core/security/audit_log.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/iso15189_calibration_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/resource_consumable_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/iso15189_calibration_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/resource_consumable_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/widgets/iso15189_calibration_panel.dart';
import 'package:akilli_kan_bagisi/features/hospital/widgets/resource_consumable_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/disaster_recovery_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/disaster_recovery_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/disaster_recovery_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Faz V2-14: Kaynak & Sarf Malzeme Yönetimi', () {
    test(
      'Kritik eşik altı sarf malzeme otomatik işaretlenir ve tek tıkla Merkezi Tedarik Talebi oluşturulur',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final initial = container.read(resourceConsumableProvider);
        expect(initial.criticalConsumableCount, greaterThanOrEqualTo(3));

        final criticalItem =
            initial.consumables.firstWhere((c) => c.isCritical);
        final order = container
            .read(resourceConsumableProvider.notifier)
            .createCentralSupplyOrder(
              itemId: criticalItem.id,
              actorName: 'Dr. Selim Kaya',
              actorRole: 'hospital',
            );

        expect(order, isNotNull);
        expect(order!.status, SupplyOrderStatus.pending);
        expect(order.requestedByMasked, isNot(contains('Selim')));

        final updated = container.read(resourceConsumableProvider);
        expect(updated.supplyOrders.length, 1);

        final logs = container.read(auditLogProvider);
        expect(
          logs.any((l) => l.action == AuditAction.centralSupplyRequested),
          isTrue,
        );
      },
    );

    testWidgets(
      'ResourceConsumablePanel kritik kırmızı uyarıyı gösterir ve butondan talep oluşturur',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ResourceConsumablePanel(
                    actorRole: 'hospital',
                    actorName: 'Dr. Ayşe Demir',
                  ),
                ),
              ),
            ),
          ),
        );

        expect(
          find.byKey(const Key('resource_critical_red_banner')),
          findsOneWidget,
        );

        final reqBtn = find.byKey(const Key('supply_request_btn_con-nat-01'));
        expect(reqBtn, findsOneWidget);
        await tester.ensureVisible(reqBtn);
        await tester.tap(reqBtn);
        await tester.pumpAndSettle();

        expect(find.text('Talep Oluşturuldu'), findsOneWidget);
        expect(find.text('Merkezi Tedarik Talepleri Takibi'), findsOneWidget);
      },
    );
  });

  group('Faz V2-14: ISO 15189 Kalibrasyon & EQA Denetimi', () {
    test(
      'Kalibrasyon yaklaşan cihazda sarı uyarı, süresi geçen cihazda kırmızı blokaj ve Audit Log üretilir',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final state = container.read(iso15189CalibrationProvider);
        expect(state.countByStatus(CalibrationStatus.dueSoon), 1);
        expect(state.countByStatus(CalibrationStatus.expiredBlocked), 1);

        final blockedDevice = state.devices.firstWhere(
          (d) => d.computeStatus() == CalibrationStatus.expiredBlocked,
        );
        expect(blockedDevice.isUsageBlocked, isTrue);

        final blockedCount = container
            .read(iso15189CalibrationProvider.notifier)
            .runCalibrationAuditCheck(
              actorName: 'Uzm. Bio. Hakan Aksoy',
              actorRole: 'ministry',
            );

        expect(blockedCount, 1);
        final logs = container.read(auditLogProvider);
        expect(
          logs.any((l) => l.action == AuditAction.iso15189DeviceBlocked),
          isTrue,
        );

        final renewed = container
            .read(iso15189CalibrationProvider.notifier)
            .renewDeviceCalibration(
              deviceId: blockedDevice.id,
              actorName: 'Uzm. Bio. Hakan Aksoy',
              actorRole: 'hospital',
            );
        expect(renewed, isTrue);

        final afterRenew = container.read(iso15189CalibrationProvider);
        expect(afterRenew.countByStatus(CalibrationStatus.expiredBlocked), 0);
      },
    );

    testWidgets(
      'Iso15189CalibrationPanel denetim taraması ve kalibrasyon yenilemeyi çalıştırır',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Iso15189CalibrationPanel(
                    actorRole: 'hospital',
                    actorName: 'Dr. Zeynep Yılmaz',
                  ),
                ),
              ),
            ),
          ),
        );

        expect(
          find.byKey(const Key('iso15189_calibration_panel')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('iso15189_audit_scan_btn')));
        await tester.pumpAndSettle();

        expect(
          find.text('ISO 15189 Değiştirilemez Denetim Günlüğü (Audit Log)'),
          findsOneWidget,
        );
      },
    );
  });

  group('Faz V2-14: İş Sürekliliği & DR Monitörü', () {
    test(
      'Aktif-Aktif RPO/RTO metrikleri izlenir ve tek tıkla Failover Tatbikatı Audit Loga kaydedilir',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final initial = container.read(disasterRecoveryProvider);
        expect(initial.nodes.length, 2);
        expect(initial.isRpoWithinSla, isTrue);
        expect(initial.isRtoWithinSla, isTrue);
        expect(initial.activePrimary.id, 'dc-ankara');

        final drill = container
            .read(disasterRecoveryProvider.notifier)
            .executeFailoverDrill(
              actorName: 'Komuta Yöneticisi Mehmet Can',
              actorRole: 'ministry',
            );

        expect(drill, isNotNull);
        expect(drill!.dataConsistencyVerified, isTrue);
        expect(drill.measuredRtoSeconds, lessThanOrEqualTo(30));

        final after = container.read(disasterRecoveryProvider);
        expect(after.activePrimary.id, 'dc-istanbul-izmir');
        expect(after.drillHistory.length, 1);

        final logs = container.read(auditLogProvider);
        expect(
          logs.any((l) => l.action == AuditAction.drFailoverDrillExecuted),
          isTrue,
        );
      },
    );

    testWidgets(
      'DisasterRecoveryPanel Failover Tatbikatı butonunu çalıştırır',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: DisasterRecoveryPanel(
                    actorRole: 'ministry',
                    actorName: 'Komuta Merkezi',
                  ),
                ),
              ),
            ),
          ),
        );

        expect(
          find.byKey(const Key('disaster_recovery_panel')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('dr_failover_drill_btn')));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('RTO: 12 sn • RPO: 0 sn • Veri Tutarlılığı: %100'),
          findsOneWidget,
        );
      },
    );
  });

  group('Faz V2-14: RBAC Rol İzolasyonu', () {
    test('donor ve patient rolleri servis aksiyonlarını tetikleyemez', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        container
            .read(resourceConsumableProvider.notifier)
            .createCentralSupplyOrder(
              itemId: 'con-nat-01',
              actorName: 'Vatandaş',
              actorRole: 'donor',
            ),
        isNull,
      );
      expect(
        container
            .read(iso15189CalibrationProvider.notifier)
            .renewDeviceCalibration(
              deviceId: 'iso-nat-03',
              actorName: 'Hasta',
              actorRole: 'patient',
            ),
        isFalse,
      );
      expect(
        container.read(disasterRecoveryProvider.notifier).executeFailoverDrill(
              actorName: 'Hastane',
              actorRole: 'hospital',
            ),
        isNull,
      );
    });

    testWidgets('donor ve patient rolleri UI panellerine erişemez',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  ResourceConsumablePanel(
                    actorRole: 'donor',
                    actorName: 'Ali',
                  ),
                  Iso15189CalibrationPanel(
                    actorRole: 'patient',
                    actorName: 'Veli',
                  ),
                  DisasterRecoveryPanel(
                    actorRole: 'hospital',
                    actorName: 'Hastane',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(
        find.byKey(const Key('resource_consumable_rbac_denied')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('iso15189_rbac_denied')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dr_rbac_denied')), findsOneWidget);
    });
  });
}
