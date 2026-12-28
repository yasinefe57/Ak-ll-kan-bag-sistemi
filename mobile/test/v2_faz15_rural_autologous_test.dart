import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/connectivity/lite_mode_provider.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/services/center_queue_service.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/widgets/center_queue_panel.dart';
import 'package:akilli_kan_bagisi/features/health_record/models/family_network_models.dart';
import 'package:akilli_kan_bagisi/features/health_record/services/family_network_service.dart';
import 'package:akilli_kan_bagisi/features/health_record/widgets/family_network_tab.dart';
import 'package:akilli_kan_bagisi/features/home/widgets/lite_mode_shell.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/autologous_donation_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/autologous_donation_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/widgets/autologous_donation_panel.dart';

void main() {
  group('Faz V2-15: Kırsal Erişim (Lite), Merkez Sırası, Aile Ağı & Otolog Bağış', () {
    testWidgets(
        'Lite Mod: yavaş bağlantıda otomatik öneri bandı ve tek tıkla ultra hafif metin görünümü',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(liteModeProvider.notifier).simulateSlowConnection();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  LiteModeSuggestionBanner(),
                  Expanded(child: Center(child: Text('Normal Ekran'))),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lite_mode_suggestion_banner')), findsOneWidget);
      await tester.tap(find.byKey(const Key('lite_mode_accept_suggestion_btn')));
      await tester.pumpAndSettle();

      expect(container.read(liteModeProvider).enabled, isTrue);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: LiteModeShell()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lite_mode_shell')), findsOneWidget);
      expect(find.text('Acil Çağrılar'), findsOneWidget);
      expect(find.text('En Yakın Merkezler'), findsOneWidget);
      expect(find.text('Temel Randevu'), findsOneWidget);
    });

    testWidgets(
        'Canlı Merkez Yoğunluğu & Online Sıra: sıra alma ve yaklaşınca bildirim simülasyonu',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: CenterQueuePanel()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Yoğunluk: Düşük'), findsOneWidget);
      expect(find.textContaining('~6 dk bekleme var'), findsOneWidget);

      await tester.tap(find.byKey(const Key('take_queue_km_ank_bilkent')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('center_queue_active_ticket_card')), findsOneWidget);
      expect(find.textContaining('SIRA-ANK-'), findsWidgets);

      // Sıra ilerlemesini simüle et (5 -> 3 -> 1: yaklaştı bildirimi tetiklenmeli)
      await tester.tap(find.byKey(const Key('center_queue_advance_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('center_queue_advance_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('center_queue_notification_banner')), findsOneWidget);
      expect(find.text('Sıranız Yaklaştı'), findsOneWidget);
    });

    test('Aile & Yakın Çevre Kan Ağı: KVKK onayı zorunluluğu ve acil çağrı', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(familyNetworkProvider.notifier);

      // KVKK onayı olmadan ekleme engellenmeli
      final rejected = notifier.addMember(
        fullName: 'Ali Veli',
        relation: FamilyRelation.parent,
        bloodGroup: '0-',
        medicalNote: 'Yok',
        kvkkConsentGranted: false,
      );
      expect(rejected, isFalse);
      expect(container.read(familyNetworkProvider).lastError, isNotNull);

      // KVKK onayı ile ekleme başarılı olmalı
      final accepted = notifier.addMember(
        fullName: 'Ali Veli',
        relation: FamilyRelation.parent,
        bloodGroup: '0-',
        medicalNote: 'Yok',
        kvkkConsentGranted: true,
      );
      expect(accepted, isTrue);

      final broadcast = notifier.sendEmergencyAlertToNetwork(
        bloodGroupNeeded: '0-',
        locationSummary: 'Çankaya / Ankara',
      );
      expect(broadcast, isNotNull);
      expect(broadcast!.recipientCount, greaterThanOrEqualTo(3));
    });

    testWidgets('Aile Kan Ağı UI: tek tıkla acil konum ve kan çağrısı gönderimi',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: FamilyNetworkTab()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('family_emergency_broadcast_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('family_broadcast_status_card')), findsOneWidget);
    });

    test('Otolog Kan Bağışı: RBAC izolasyonu, nadir fenotip & hekim onayı doğrulaması',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(autologousDonationProvider.notifier);

      // Örnek kayıtta doğru tıbbi isimlendirme bulunmalı
      expect(
        container.read(autologousDonationProvider).records.first.bloodGroup,
        '0- (Bombay Fenotipi - Oh)',
      );

      // Donor rolüyle rezervasyon kilidi oluşturulamamalı
      final blocked = notifier.createAutologousReservation(
        actorRole: 'donor',
        patientFullName: 'Zeynep Kaya',
        protocolNo: 'PRT-2026-9901',
        bloodGroup: '0- (Bombay Fenotipi - Oh)',
        plannedSurgeryDate: DateTime.now().add(const Duration(days: 10)),
        hospitalName: 'Ankara Şehir Hastanesi',
        physicianApprovalConfirmed: true,
      );
      expect(blocked, isNull);
      expect(container.read(autologousDonationProvider).lastError,
          contains('RBAC Engeli'));

      // Rutin (nadir olmayan) kan grubu engellenmeli
      final routineBlocked = notifier.createAutologousReservation(
        actorRole: 'hospital',
        patientFullName: 'Zeynep Kaya',
        protocolNo: 'PRT-2026-9901',
        bloodGroup: 'A+',
        plannedSurgeryDate: DateTime.now().add(const Duration(days: 10)),
        hospitalName: 'Ankara Şehir Hastanesi',
        physicianApprovalConfirmed: true,
      );
      expect(routineBlocked, isNull);
      expect(container.read(autologousDonationProvider).lastError,
          contains('İsraf Önleme Kuralı'));

      // Hekim onayı olmadan engellenmeli
      final unapprovedBlocked = notifier.createAutologousReservation(
        actorRole: 'hospital',
        patientFullName: 'Zeynep Kaya',
        protocolNo: 'PRT-2026-9901',
        bloodGroup: 'Rh-null (Altın Kan)',
        plannedSurgeryDate: DateTime.now().add(const Duration(days: 10)),
        hospitalName: 'Ankara Şehir Hastanesi',
        physicianApprovalConfirmed: false,
      );
      expect(unapprovedBlocked, isNull);
      expect(container.read(autologousDonationProvider).lastError,
          contains('Hekim Onayı Gerekli'));

      // Hospital/Hekim rolüyle nadir fenotip ve hekim onayıyla oluşturulabilmeli
      final created = notifier.createAutologousReservation(
        actorRole: 'hospital',
        patientFullName: 'Zeynep Kaya',
        protocolNo: 'PRT-2026-9901',
        bloodGroup: 'Rh-null (Altın Kan)',
        plannedSurgeryDate: DateTime.now().add(const Duration(days: 10)),
        hospitalName: 'Ankara Şehir Hastanesi',
        physicianApprovalConfirmed: true,
      );
      expect(created, isNotNull);
      expect(created!.isReservationLocked, isTrue);
      expect(created.remainingStorageDays(), greaterThanOrEqualTo(34));
      expect(notifier.verifyExclusiveLock(created.id, 'PRT-2026-9901'), isTrue);
      expect(notifier.verifyExclusiveLock(created.id, 'PRT-2026-0000'), isFalse);
    });

    testWidgets(
        'Nadir Kan Grubu & Özel Vaka Otolog Kilidi: standart bağışçıya gizli, hekim onayı ve hemovijilans notu',
        (tester) async {
      // 1) Standart bağışçı rolünde kart kesinlikle görünmemeli
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AutologousDonationPanel(
                  hospitalName: 'Ankara Bilkent Şehir Hastanesi',
                  actorRole: 'donor',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hospital_autologous_panel')), findsNothing);

      // 2) Hastane / Hekim rolünde görünmeli ve tüm kısıtlamaları uygulamalı
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AutologousDonationPanel(
                  hospitalName: 'Ankara Bilkent Şehir Hastanesi',
                  actorRole: 'hospital',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hospital_autologous_panel')), findsOneWidget);
      expect(find.text('Nadir Kan Grubu & Özel Vaka Otolog Kilidi'), findsOneWidget);
      expect(
        find.text(
          'Rutin ameliyatlarda israfı önlemek amacıyla yalnızca nadir fenotip veya çoklu antikor bulunan hastalar için hekim onayıyla ünite kilidi oluşturulabilir.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('=T202600918452'), findsOneWidget);
      expect(find.textContaining('0- (Bombay Fenotipi - Oh)'), findsWidgets);
      expect(find.textContaining('AB- (Bombay Alt Tip)'), findsNothing);
      expect(
        find.text(
          'Sadece ilgili hasta için geçerlidir; kullanılmaması halinde genel hasta havuzuna aktarılamaz (imha protokolü uygulanır).',
        ),
        findsOneWidget,
      );

      // Dropdown 2 kategori altında 7 nadir/kritik kan grubu seçeneğini içermeli
      expect(kRareAutologousBloodGroups, const [
        '0 Rh- (Genel Verici - Kritik Stok)',
        'AB Rh- (Türkiye\'de En Nadir Standart Grup)',
        'B Rh- (Nadir Rh Negatif)',
        'A Rh- (Rh Negatif)',
        '0- (Bombay Fenotipi - Oh)',
        'Rh-null (Altın Kan)',
        'Kell Negatif / Çoklu Antikor Pozitif',
      ]);

      // Başlangıçta buton pasif olmalı
      FilledButton createBtn() => tester.widget<FilledButton>(
            find.byKey(const Key('autologous_create_btn')),
          );
      expect(createBtn().onPressed, isNull);

      // Sadece Hasta Adı + Protokol No doluyken (checkbox işaretsiz) hâlâ pasif olmalı
      await tester.enterText(
        find.byKey(const Key('autologous_patient_name_field')),
        'Mehmet Yılmaz',
      );
      await tester.enterText(
        find.byKey(const Key('autologous_protocol_field')),
        'PRT-2026-9950',
      );
      await tester.pumpAndSettle();
      expect(createBtn().onPressed, isNull);

      // Onay kutucuğu işaretlenince buton aktif olmalı
      await tester.tap(
        find.byKey(const Key('autologous_physician_approval_checkbox')),
      );
      await tester.pumpAndSettle();
      expect(createBtn().onPressed, isNotNull);

      // Kilit oluşturulduğunda yeni kart eklenmeli ve hemovijilans notu 2 karta çıkmalı
      await tester.tap(find.byKey(const Key('autologous_create_btn')));
      await tester.pumpAndSettle();

      expect(find.textContaining('PRT-2026-9950'), findsOneWidget);
      expect(
        find.text(
          'Sadece ilgili hasta için geçerlidir; kullanılmaması halinde genel hasta havuzuna aktarılamaz (imha protokolü uygulanır).',
        ),
        findsNWidgets(2),
      );
      // Form sıfırlandığı için buton tekrar pasif olmalı
      expect(createBtn().onPressed, isNull);
    });
  });
}
