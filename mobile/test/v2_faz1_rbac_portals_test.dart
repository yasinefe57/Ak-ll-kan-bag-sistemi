import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/features/auth/models/auth_models.dart';
import 'package:akilli_kan_bagisi/features/auth/providers/auth_provider.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/hospital_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/presentation/hospital_portal_page.dart';
import 'package:akilli_kan_bagisi/features/hospital/providers/hospital_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/ministry_provider.dart';
import 'package:akilli_kan_bagisi/main.dart';

void main() {
  group('Faz V2-1 — RBAC, Hastane Portalı ve Ulusal Komuta Merkezi', () {
    test('Hasta adı KVKK uyumlu şekilde otomatik maskelenir', () {
      expect(maskPatientName('Ahmet Yılmaz'), 'A*** Y***');
      expect(maskPatientName('  zeynep   kaya '), 'Z*** K***');
      expect(maskPatientName(''), '***');
    });

    test('Hastane portalında doğrulanmış istem ve cross-match güncellemesi çalışır',
        () {
      final notifier = HospitalPortalNotifier();
      final initialCount = notifier.state.orders.length;

      final order = notifier.createVerifiedOrder(
        protocolNo: 'prt-2026-9901',
        patientFullName: 'Ayşe Demir',
        department: 'Acil Servis (Kırmızı Alan)',
        bloodGroup: '0-',
        units: 2,
        isCritical: true,
      );

      expect(order.protocolNo, 'PRT-2026-9901');
      expect(order.patientMaskedName, 'A*** D***');
      expect(notifier.state.orders.length, initialCount + 1);

      final beforeUnits = notifier.state.stocks
          .firstWhere((s) => s.bloodGroup == '0-')
          .availableUnits;

      notifier.updateCrossMatchStatus(
        order.id,
        CrossMatchStatus.readyForTransfusion,
      );

      final updatedOrder =
          notifier.state.orders.firstWhere((o) => o.id == order.id);
      expect(
        updatedOrder.crossMatchStatus,
        CrossMatchStatus.readyForTransfusion,
      );

      final afterUnits = notifier.state.stocks
          .firstWhere((s) => s.bloodGroup == '0-')
          .availableUnits;
      expect(afterUnits, beforeUnits - 2);
    });

    test('Bakanlık Komuta Merkezinde kan otobüsü ve bölgesel alarm yönetilir',
        () {
      final notifier = MinistryCommandNotifier();
      expect(notifier.state.criticalProvinceCount, greaterThan(0));
      final firstBus = notifier.state.bloodBuses.first;
      final wasActive = firstBus.isActive;

      notifier.toggleBusActive(firstBus.id);
      expect(
        notifier.state.bloodBuses
            .firstWhere((b) => b.id == firstBus.id)
            .isActive,
        !wasActive,
      );

      notifier.sendRegionalAlert('İstanbul');
      expect(notifier.state.lastAlertMessage, contains('İstanbul'));
    });

    testWidgets(
      'Demo Rol Seçici ile Hastane ve Bakanlık portallarına geçiş yapılabilir',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: AkilliKanBagisiApp(),
          ),
        );

        // Giriş ekranındaki Demo Rol Seçici ile Hastane Portalına geç
        await tester.ensureVisible(find.byKey(const Key('demo_role_hospital')));
        await tester.tap(find.byKey(const Key('demo_role_hospital')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.byType(HospitalPortalPage), findsOneWidget);
        expect(find.text('Hastane / Hekim Transfüzyon Portalı'), findsOneWidget);

        // Üst menüdeki Demo Rol Seçici ile Bakanlık Komuta'ya geç
        final element = tester.element(find.byType(Scaffold).first);
        final container = ProviderScope.containerOf(element);
        expect(container.read(authProvider).user?.role, AuthRole.hospital);

        container.read(authProvider.notifier).switchDemoRole(AuthRole.admin);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(container.read(authProvider).user?.role, AuthRole.admin);
        expect(
          find.text('Bakanlık / Ulusal Kan Komuta Merkezi'),
          findsOneWidget,
        );
      },
    );
  });
}
