import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/connectivity/lite_mode_provider.dart';
import 'package:akilli_kan_bagisi/core/connectivity/lite_offline_queue_provider.dart';
import 'package:akilli_kan_bagisi/features/auth/models/auth_models.dart';
import 'package:akilli_kan_bagisi/features/auth/providers/auth_provider.dart';
import 'package:akilli_kan_bagisi/features/home/widgets/lite_mode_shell.dart';

void main() {
  group('RBAC Lite / Düşük Veri Modu ve Çevrimdışı Kuyruk', () {
    test('Çevrimdışı kuyruk kalıcılık (localStorage soyutlaması) ve senkronizasyon', () {
      final storage = createOfflineQueueStorage();
      final notifier1 = LiteOfflineQueueNotifier(storage: storage);

      notifier1.enqueue(
        role: AuthRole.hospital,
        actionType: OfflineQueueActionType.bloodOrder,
        title: 'Acil İstem: 0- (Eritrosit)',
        detail: '2 Ünite • Acil Servis • PRT-****12',
      );
      notifier1.enqueue(
        role: AuthRole.admin,
        actionType: OfflineQueueActionType.transferDecision,
        title: 'Transfer Onaylandı: TRF-2026-401',
        detail: 'Ankara -> İstanbul • 0- (12 Ünite)',
      );

      expect(notifier1.state.pendingCount, 2);

      // Aynı depodan yeni notifier oluşturulduğunda kuyruk geri yüklenmeli
      final notifier2 = LiteOfflineQueueNotifier(storage: storage);
      expect(notifier2.state.pendingCount, 2);
      expect(notifier2.state.items.first.title, contains('TRF-2026-401'));

      final synced = notifier2.syncAll();
      expect(synced, 2);
      expect(notifier2.state.pendingCount, 0);
      expect(
        buildOfflineSyncToastMessage(synced),
        'Bağlantı sağlandı, bekleyen 2 işlem başarıyla senkronize edildi',
      );

      // Temizlenen kuyruk yeniden açıldığında boş olmalı
      final notifier3 = LiteOfflineQueueNotifier(storage: storage);
      expect(notifier3.state.pendingCount, 0);
    });

    testWidgets(
      'Bağışçı Lite: adres/telefon listesi, randevu kuyruğu ve Senkronize Et bildirimi',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        container.read(liteModeProvider.notifier).setEnabled(true);
        container.read(authProvider.notifier).switchDemoRole(AuthRole.donor);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(body: LiteModeShell()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('lite_mode_role_badge')), findsOneWidget);
        expect(find.text('Bağışçı Lite'), findsOneWidget);

        // En Yakın Merkezler sekmesinde açık adres ve telefon numarası görünmeli
        await tester.tap(find.byKey(const Key('lite_tab_centers')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Atatürk Bulvarı No: 124'), findsOneWidget);
        expect(find.textContaining('0312 430 18 68'), findsOneWidget);

        // Temel Randevu sekmesinden randevu alınca çevrimdışı kuyruk 1 olmalı
        await tester.tap(find.byKey(const Key('lite_tab_appointment')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('lite_book_appointment_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Bekleyen 1 İşlem'), findsOneWidget);
        expect(find.byKey(const Key('lite_queue_sync_btn')), findsOneWidget);

        // Senkronize Et butonuna basınca kuyruk temizlenmeli ve toast çıkmalı
        await tester.tap(find.byKey(const Key('lite_queue_sync_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Bekleyen 1 İşlem'), findsNothing);
        expect(
          find.text(
            'Bağlantı sağlandı, bekleyen 1 işlem başarıyla senkronize edildi',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Hastane / Hekim Lite: anlık rol geçişi, hızlı istem, cross-match ve çevrimdışı kuyruk',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        container.read(liteModeProvider.notifier).setEnabled(true);
        container.read(authProvider.notifier).switchDemoRole(AuthRole.donor);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(body: LiteModeShell()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Bağışçı Lite'), findsOneWidget);

        // Rol anında Hastane / Hekim olarak değiştirildiğinde Lite ekranı güncellenmeli
        container.read(authProvider.notifier).switchDemoRole(AuthRole.hospital);
        await tester.pumpAndSettle();

        expect(find.text('Hastane Lite'), findsOneWidget);
        expect(find.text('Hızlı Acil İstem'), findsOneWidget);
        expect(find.text('Bekleyen Cross-Match'), findsOneWidget);
        expect(find.text('Çevrimdışı Kuyruk'), findsOneWidget);

        // 1) Hızlı Acil İstem gönder
        await tester.tap(find.byKey(const Key('lite_hospital_submit_order_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Bekleyen 1 İşlem'), findsOneWidget);

        // 2) Bekleyen Cross-Match: maskelenmiş kod, ISBT, Uyumlu ve e-İmza
        await tester.tap(find.byKey(const Key('lite_hospital_tab_crossmatch')));
        await tester.pumpAndSettle();

        expect(find.textContaining('PRT-****'), findsWidgets);
        expect(find.textContaining('ISBT-900412'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('lite_cm_compatible_ord-101')),
        );
        await tester.tap(find.byKey(const Key('lite_cm_compatible_ord-101')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('lite_cm_esign_ord-101')),
        );
        await tester.tap(find.byKey(const Key('lite_cm_esign_ord-101')));
        await tester.pumpAndSettle();

        expect(find.text('Bekleyen 3 İşlem'), findsOneWidget);

        // 3) Çevrimdışı Kuyruk sekmesinde bekleyen işlemler listelenmeli
        await tester.tap(find.byKey(const Key('lite_hospital_tab_queue')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('lite_offline_queue_view')), findsOneWidget);
        expect(find.textContaining('Senkronizasyon Bekliyor'), findsNWidgets(3));
      },
    );

    testWidgets(
      'Bakanlık / Komuta Lite: kritik stok alarmları, acil SMS, transfer onayı ve Normal Mod senkronizasyonu',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        container.read(liteModeProvider.notifier).setEnabled(true);
        container.read(authProvider.notifier).switchDemoRole(AuthRole.admin);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(body: LiteModeShell()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bakanlık Lite'), findsOneWidget);
        expect(find.text('Kritik Stok Alarmları'), findsOneWidget);
        expect(find.text('Acil Seferberlik / SMS'), findsOneWidget);
        expect(find.text('Hızlı Transfer Onayı'), findsOneWidget);

        // 1) Yalnızca kritik (kırmızı) iller tabloda yer almalı
        expect(find.text('İstanbul'), findsOneWidget);
        expect(find.text('İzmir'), findsOneWidget);
        expect(find.text('Adana'), findsOneWidget);
        expect(find.text('Konya'), findsNothing);
        expect(find.text('Antalya'), findsNothing);

        // 2) Acil Seferberlik / SMS gönder
        await tester.tap(find.byKey(const Key('lite_ministry_tab_sms')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('lite_ministry_send_sms_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Bekleyen 1 İşlem'), findsOneWidget);

        // 3) Hızlı Transfer Onayı: tek tıkla Onayla
        await tester.tap(find.byKey(const Key('lite_ministry_tab_transfers')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('lite_transfer_approve_TRF-2026-401')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Bekleyen 2 İşlem'), findsOneWidget);

        // 4) Normal Mod'a dönünce kuyruk otomatik senkronize edilip toast gösterilmeli
        await tester.tap(find.byKey(const Key('lite_mode_exit_btn')));
        await tester.pumpAndSettle();

        expect(container.read(liteModeProvider).enabled, isFalse);
        expect(container.read(liteOfflineQueueProvider).pendingCount, 0);
        expect(
          find.text(
            'Bağlantı sağlandı, bekleyen 2 işlem başarıyla senkronize edildi',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
