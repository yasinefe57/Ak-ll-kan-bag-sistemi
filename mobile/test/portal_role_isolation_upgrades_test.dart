import 'package:akilli_kan_bagisi/features/auth/models/auth_models.dart';
import 'package:akilli_kan_bagisi/features/auth/providers/auth_provider.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/models/blood_bank_models.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/presentation/donor_appointments_page.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/providers/blood_bank_provider.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/hospital_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/presentation/hospital_portal_page.dart';
import 'package:akilli_kan_bagisi/features/hospital/presentation/hospital_stock_supply_page.dart';
import 'package:akilli_kan_bagisi/features/hospital/providers/hospital_provider.dart';
import 'package:akilli_kan_bagisi/features/notifications/presentation/notification_center_page.dart';
import 'package:akilli_kan_bagisi/features/notifications/providers/notification_provider.dart';
import 'package:akilli_kan_bagisi/features/request/models/blood_request_model.dart';
import 'package:akilli_kan_bagisi/features/request/providers/emergency_request_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('5 Portal Rol Ayrımı, Klinik Güvenlik ve KVKK Güncellemeleri', () {
    testWidgets(
      '1. Bağışçı Portalı Randevularım: Aktif/Geçmiş sekmeleri, 12 saat kala onay, QR modal ve etik iptal',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Scaffold(
                body: DonorAppointmentsPage(onFindCenters: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Demo randevu oluştur ve Aktif Randevularım'da gör
        await tester.tap(find.byKey(const Key('donor_appointments_demo_sim_btn')));
        await tester.pumpAndSettle();

        final activeApts = container.read(bloodBankProvider).activeAppointments;
        expect(activeApts.length, 1);
        final apt = activeApts.first;

        expect(find.text('Geleceğimi Onayla'), findsOneWidget);
        expect(find.textContaining('Ameliyat Takas Kodu:'), findsOneWidget);

        // 12 saat kala katılım onayı -> "Onaylandı" rozeti
        await tester.tap(find.byKey(Key('donor_apt_confirm_btn_${apt.id}')));
        await tester.pumpAndSettle();

        expect(
          container.read(bloodBankProvider).activeAppointments.first.status,
          AppointmentStatus.confirmed,
        );
        expect(find.text('Onaylandı'), findsOneWidget);

        // QR Check-in modalı açılır
        await tester.tap(find.byKey(Key('qr_checkin_tap_${apt.id}')));
        await tester.pumpAndSettle();
        expect(find.byKey(Key('qr_modal_box_${apt.id}')), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        // Etik iptal akışı -> 12 saat bilgilendirmesi + Geçmiş Randevularım'a taşınma
        await tester.tap(find.byKey(Key('donor_apt_cancel_btn_${apt.id}')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('en az 12 saat önce iptal etmeniz önerilir'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(Key('ethical_cancel_confirm_btn_${apt.id}')));
        await tester.pumpAndSettle();

        expect(container.read(bloodBankProvider).activeAppointments, isEmpty);
        expect(
          container.read(bloodBankProvider).closedAppointments.first.status,
          AppointmentStatus.cancelledByUser,
        );
      },
    );

    test('2. Hastane Portalı Yayındaki Talepler: 24s TTL sıfırlama, karşılanma ilerlemesi, yayından kaldırma ve Bakanlığa ihbar', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final initialVerified =
          container.read(requestModerationProvider).verifiedRequests;
      expect(initialVerified, isNotEmpty);
      final target = initialVerified.first;

      // Karşılanma ilerlemesi ve kalan süre formatı
      expect(target.formattedRemainingTtl(), contains('sa'));
      expect(target.unitsNeeded, greaterThanOrEqualTo(1));

      // TTL Yenile -> 24 sa 00 dk olarak sıfırlanır
      final now = DateTime.now();
      final renewed = container
          .read(requestModerationProvider.notifier)
          .renewRequestTtl(target.id, now: now);
      expect(renewed, isNotNull);
      expect(renewed!.formattedRemainingTtl(now: now), '24 sa 00 dk');

      // Bakanlığa şüpheli talep ihbarı düşer
      final ministryBefore = container
          .read(roleNotificationsProvider)
          .ministryItems
          .length;
      container.read(roleNotificationsProvider.notifier).addMinistrySuspiciousReport(
            requestId: target.id,
            hospitalName: target.hospitalName,
            bloodGroup: target.bloodGroup,
            reason: 'Hasta protokol numarası tutarsız',
            reporterName: 'Dr. Test Hekim',
          );
      final ministryAfter = container
          .read(roleNotificationsProvider)
          .ministryItems
          .length;
      expect(ministryAfter, ministryBefore + 1);

      // İhtiyaç Karşılandı / Yayından Kaldır -> listeden düşer
      final closed = container
          .read(requestModerationProvider.notifier)
          .closeRequestAsFulfilled(target.id);
      expect(closed?.verificationStatus, RequestVerificationStatus.fulfilledClosed);
      expect(
        container
            .read(requestModerationProvider)
            .verifiedRequests
            .any((r) => r.id == target.id),
        isFalse,
      );
    });

    test('3. Hastane Portalı Cross-Match: Hasta başı doğrulama, e-İmza, transfüzyon başlatma ve reaksiyon kaydı', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(hospitalPortalProvider.notifier);
      // ord-103 başlangıçta Transfüzyona Hazır
      final orderBefore = container
          .read(hospitalPortalProvider)
          .orders
          .firstWhere((o) => o.id == 'ord-103');
      expect(orderBefore.crossMatchStatus, CrossMatchStatus.readyForTransfusion);
      expect(orderBefore.canStartTransfusion, isFalse);

      // Hasta başı doğrulama + 5070 e-İmza tamamlanınca transfüzyon başlatılabilir
      notifier.markBedsideVerified('ord-103');
      notifier.applyElectronicSignature('ord-103', doctorName: 'Uzm. Dr. Ayşe');

      final orderReady = container
          .read(hospitalPortalProvider)
          .orders
          .firstWhere((o) => o.id == 'ord-103');
      expect(orderReady.bedsideVerified, isTrue);
      expect(orderReady.eSignature, isNotNull);
      expect(orderReady.canStartTransfusion, isTrue);

      final started = notifier.startTransfusion('ord-103');
      expect(started, isTrue);

      // Reaksiyon bildirimi geçmiş reaksiyonlara eklenir
      notifier.recordOrderReaction('ord-103', 'Ateş / Febril Reaksiyon (2026)');
      final orderAfterReaction = container
          .read(hospitalPortalProvider)
          .orders
          .firstWhere((o) => o.id == 'ord-103');
      expect(
        orderAfterReaction.pastReactions,
        contains('Ateş / Febril Reaksiyon (2026)'),
      );
    });

    testWidgets(
      '4. Hastane Stok & Tedarik Yönetimi: Bağışçı içerikleri yok, 8 grup kurumsal stok & Eritrosit/Plazma uyumluluğu',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        String? requestedGroup;

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Scaffold(
                body: HospitalStockSupplyPage(
                  onCreateEmergencyRequest: ({bloodGroup}) {
                    requestedGroup = bloodGroup;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Bağışçıya özel içerikler kaldırılmış olmalı
        expect(find.text('Halka Açık İhtiyaç Durumu'), findsNothing);
        expect(find.text('Bağış Randevusu Al'), findsNothing);
        expect(find.text('Çevrenle Paylaş'), findsNothing);

        // Kurumsal başlık, aksiyonlar ve stok kartları görünür
        expect(find.text('Hastane Stok & Tedarik Yönetimi'), findsOneWidget);
        expect(
          find.text('Bölge Kan Merkezinden Stok Talep Et'),
          findsOneWidget,
        );
        expect(find.text('Yeni Acil Talep Oluştur'), findsOneWidget);
        expect(find.text('0-: 4 Ünite • Kritik'), findsOneWidget);

        // Bu Grup İçin Talep Aç butonu çalışır
        await tester.ensureVisible(
          find.byKey(const Key('hospital_stock_request_btn_0-')),
        );
        await tester.tap(find.byKey(const Key('hospital_stock_request_btn_0-')));
        expect(requestedGroup, '0-');

        // Plazma uyumluluğu seçilebilir
        await tester.ensureVisible(find.byKey(const Key('compat_mode_plasma')));
        await tester.tap(find.byKey(const Key('compat_mode_plasma')));
        await tester.pumpAndSettle();
        expect(find.text('Plazma Verebileceği Gruplar'), findsOneWidget);
      },
    );

    testWidgets(
      '5. Rol Bazlı İzole Bildirim Kutuları: Her rol sadece kendi bildirimlerini görür ve Tümünü Okundu İşaretle zil sayacını sıfırlar',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        // Hastane rolüne geç
        container.read(authProvider.notifier).switchDemoRole(AuthRole.hospital);
        expect(
          container.read(activeRoleUnreadNotificationCountProvider),
          greaterThan(0),
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(body: NotificationCenterPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('role_inbox_hospital')), findsOneWidget);
        expect(find.textContaining('Cross-Match Sonucu Hazır'), findsOneWidget);
        // Bakanlık bildirimi Hastane kutusunda görünmemeli
        expect(find.textContaining('Lookback / Recall'), findsNothing);

        // Tümünü Okundu İşaretle -> Hastane zil sayacı 0 olur
        await tester.tap(find.byKey(const Key('mark_all_read_hospital')));
        await tester.pumpAndSettle();
        expect(container.read(activeRoleUnreadNotificationCountProvider), 0);

        // Bakanlık rolüne geç -> kendi izole sayacı hâlâ > 0
        container.read(authProvider.notifier).switchDemoRole(AuthRole.admin);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('role_inbox_admin')), findsOneWidget);
        expect(
          container.read(activeRoleUnreadNotificationCountProvider),
          greaterThan(0),
        );
        expect(
          find.textContaining('Lookback / Recall Enfeksiyon Uyarısı'),
          findsOneWidget,
        );
        expect(find.textContaining('Cross-Match Sonucu Hazır'), findsNothing);

        // Bakanlık Tümünü Okundu İşaretle -> 0 olur
        await tester.tap(find.byKey(const Key('mark_all_read_admin')));
        await tester.pumpAndSettle();
        expect(container.read(activeRoleUnreadNotificationCountProvider), 0);
      },
    );

    testWidgets(
      'Hastane Portalı ekranı sorunsuz render olur',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(authProvider.notifier).switchDemoRole(AuthRole.hospital);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(body: HospitalPortalPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Yayındaki Doğrulanmış Talepler (24 Saat TTL & Güvenlik)'),
          findsOneWidget,
        );
      },
    );
  });
}
