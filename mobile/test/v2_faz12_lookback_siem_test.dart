import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/security/audit_log.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/lookback_recall_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/lookback_recall_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/widgets/lookback_recall_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/siem_zerotrust_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/siem_zerotrust_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/siem_zerotrust_panel.dart';

void main() {
  group('Faz V2-12 Lookback & Recall Motoru', () {
    test('Donör kodu, ISBT 128 ve risk türüne göre vakaları filtreler', () {
      final notifier = LookbackRecallNotifier();
      final all = notifier.state;
      expect(all.length, 3);

      final byIsbt =
          LookbackRecallNotifier.filterCases(all, 'TR-IST-2026-991042');
      expect(byIsbt.length, 1);
      expect(byIsbt.first.caseId, 'LBK-2026-014');

      final byRisk = LookbackRecallNotifier.filterCases(all, 'HCV');
      expect(byRisk.length, 1);
      expect(byRisk.first.caseId, 'LBK-2026-011');
    });

    test(
      'initiateRecall stok ve transferdeki üniteleri karantinaya alır, transfüze alıcılara bildirim işaretler',
      () {
        final notifier = LookbackRecallNotifier();
        final result = notifier.initiateRecall(
          'LBK-2026-014',
          actorName: 'Dr. Ahmet Yılmaz',
        );

        expect(result.quarantinedCount, 2); // 1 inStock + 1 transferred
        expect(result.recipientAlertsSent, 1); // 1 transfused

        final updated =
            notifier.state.firstWhere((c) => c.caseId == 'LBK-2026-014');
        expect(updated.recallInitiated, isTrue);
        expect(updated.inStockCount, 0);
        expect(updated.transferredCount, 0);
        expect(updated.quarantinedCount, 2);
        expect(updated.alertSentCount, 1);
        expect(updated.initiatedByMasked, contains('***'));
      },
    );

    test('quarantineComponent tekil stok/transfer ünitesini karantinaya alır', () {
      final notifier = LookbackRecallNotifier();
      final ok = notifier.quarantineComponent(
        'LBK-2026-011',
        'TR-ANK-2026-774120',
      );
      expect(ok, isTrue);

      final updated =
          notifier.state.firstWhere((c) => c.caseId == 'LBK-2026-011');
      final comp = updated.components
          .firstWhere((c) => c.isbtCode == 'TR-ANK-2026-774120');
      expect(comp.status, ComponentTraceStatus.quarantined);
    });
  });

  group('Faz V2-12 SIEM & Zero-Trust Motoru', () {
    test('Step-Up doğrulama yalnızca 6 haneli sayısal kodları kabul eder', () {
      final notifier = SiemZeroTrustNotifier();
      expect(notifier.state.isStepUpValid, isFalse);

      expect(notifier.verifyStepUpCode('123'), isFalse);
      expect(notifier.verifyStepUpCode('abcdef'), isFalse);
      expect(notifier.state.isStepUpValid, isFalse);

      expect(notifier.verifyStepUpCode('654321'), isTrue);
      expect(notifier.state.isStepUpValid, isTrue);
    });

    test('quarantineEvent ve dismissEvent olay durumlarını günceller', () {
      final notifier = SiemZeroTrustNotifier();
      final initialActive = notifier.state.activeThreatCount;
      final initialBlocked = notifier.state.blockedAttempts24h;

      final qOk = notifier.quarantineEvent('SIEM-9041');
      expect(qOk, isTrue);
      expect(notifier.state.activeThreatCount, initialActive - 1);
      expect(notifier.state.blockedAttempts24h, initialBlocked + 1);

      final dOk = notifier.dismissEvent('SIEM-9038');
      expect(dOk, isTrue);
      expect(notifier.state.activeThreatCount, initialActive - 2);
    });

    test('KVKK gereği SIEM kaynak IP adresleri maskeli tutulur', () {
      final notifier = SiemZeroTrustNotifier();
      for (final event in notifier.state.events) {
        expect(event.sourceIpMasked, contains('**'));
      }
    });
  });

  group('Faz V2-12 Widget Testleri', () {
    testWidgets(
      'LookbackRecallPanel Step-Up doğrulaması sonrası Recall başlatır ve Audit Log kaydeder',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: LookbackRecallPanel(
                    actorRole: 'hospital',
                    actorName: 'Dr. Zeynep Kaya',
                  ),
                ),
              ),
            ),
          ),
        );

        expect(
          find.text('Geriye Dönük İzleme (Lookback & Recall)'),
          findsOneWidget,
        );

        final recallBtn = find.byKey(const Key('lookback_recall_btn'));
        await tester.ensureVisible(recallBtn);
        await tester.tap(recallBtn);
        await tester.pumpAndSettle();

        // Zero-Trust Step-Up dialogu açılır
        expect(
          find.text('Zero-Trust Step-Up Doğrulaması'),
          findsOneWidget,
        );
        await tester
            .tap(find.byKey(const Key('lookback_stepup_confirm_btn')));
        await tester.pumpAndSettle();

        expect(find.text('RECALL AKTİF'), findsOneWidget);

        final logs = container.read(auditLogProvider);
        expect(
          logs.any((e) => e.action == AuditAction.zeroTrustStepUpVerified),
          isTrue,
        );
        expect(
          logs.any((e) => e.action == AuditAction.lookbackRecallInitiated),
          isTrue,
        );
      },
    );

    testWidgets(
      'SiemZeroTrustPanel olay filtreleme, karantina ve Audit Log kaydı çalışır',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: SiemZeroTrustPanel(),
                ),
              ),
            ),
          ),
        );

        expect(
          find.text('Ulusal Siber Güvenlik (SIEM & Zero-Trust)'),
          findsOneWidget,
        );
        expect(
          find.text('Zero-Trust En Az Ayrıcalık (Least Privilege) RBAC Matrisi'),
          findsOneWidget,
        );

        final qBtn = find.byKey(const Key('siem_quarantine_SIEM-9041'));
        await tester.ensureVisible(qBtn);
        await tester.tap(qBtn);
        await tester.pumpAndSettle();

        final logs = container.read(auditLogProvider);
        expect(
          logs.any((e) => e.action == AuditAction.siemSessionQuarantined),
          isTrue,
        );
      },
    );
  });
}
