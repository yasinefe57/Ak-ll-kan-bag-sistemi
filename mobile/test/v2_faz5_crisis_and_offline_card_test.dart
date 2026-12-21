import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/theme/app_theme.dart';
import 'package:akilli_kan_bagisi/core/widgets/qr_code_box.dart';
import 'package:akilli_kan_bagisi/features/auth/presentation/auth_page.dart';
import 'package:akilli_kan_bagisi/features/health_record/presentation/offline_emergency_card_page.dart';
import 'package:akilli_kan_bagisi/features/health_record/providers/offline_emergency_card_provider.dart';
import 'package:akilli_kan_bagisi/features/health_record/services/offline_emergency_card_store.dart';
import 'package:akilli_kan_bagisi/features/ministry/presentation/ministry_command_page.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/crisis_mode_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/crisis_mode_banner.dart';

void main() {
  group('Faz V2-5: Ulusal Afet / Kriz Modu Durum ve Arayüz Testleri', () {
    test('CrisisModeNotifier aktivasyon ve sonlandırma durumlarını doğru yönetir',
        () {
      final notifier = CrisisModeNotifier();
      expect(notifier.state.isActive, isFalse);

      final now = DateTime(2026, 12, 21, 14, 30);
      notifier.activate(
        affectedRegion: 'Ege Bölgesi / İzmir',
        announcement: 'Acil kan seferberliği başlatıldı.',
        priorityBloodGroups: const ['0-', 'AB-'],
        now: now,
      );

      expect(notifier.state.isActive, isTrue);
      expect(notifier.state.affectedRegion, 'Ege Bölgesi / İzmir');
      expect(notifier.state.priorityBloodGroups, ['0-', 'AB-']);
      expect(notifier.state.activatedAt, now);
      expect(notifier.state.formattedActivatedTime, '21.12.2026 14:30');

      notifier.deactivate();
      expect(notifier.state.isActive, isFalse);
      expect(notifier.state.activatedAt, isNull);
    });

    testWidgets('CrisisModeBanner yalnızca Afet Modu aktifken görünür',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: Column(
                children: [
                  CrisisModeBanner(),
                  Expanded(child: Center(child: Text('İçerik'))),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('global_crisis_mode_banner')), findsNothing);

      container.read(crisisModeProvider.notifier).activate(
            affectedRegion: 'Marmara / İstanbul',
            priorityBloodGroups: const ['0-', 'A-'],
          );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('global_crisis_mode_banner')), findsOneWidget);
      expect(find.text('ULUSAL AFET / KRİZ MODU AKTİF'), findsOneWidget);
      expect(find.text('Marmara / İstanbul'), findsOneWidget);

      container.read(crisisModeProvider.notifier).deactivate();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('global_crisis_mode_banner')), findsNothing);
    });

    testWidgets(
        'Bakanlık Komuta Merkezinden onay diyalogu ile Afet Modu açılıp kapatılır',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: Column(
                children: [
                  CrisisModeBanner(),
                  Expanded(child: MinistryCommandPage()),
                ],
              ),
            ),
          ),
        ),
      );

      final toggleBtn = find.byKey(const Key('ministry_crisis_toggle_btn'));
      expect(toggleBtn, findsOneWidget);

      await tester.tap(toggleBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('crisis_confirm_start_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('crisis_confirm_start_btn')));
      await tester.pumpAndSettle();

      expect(container.read(crisisModeProvider).isActive, isTrue);
      expect(find.byKey(const Key('global_crisis_mode_banner')), findsOneWidget);

      // Sonlandırma akışı
      await tester.tap(toggleBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('crisis_confirm_stop_btn')), findsOneWidget);
      await tester.tap(find.byKey(const Key('crisis_confirm_stop_btn')));
      await tester.pumpAndSettle();

      expect(container.read(crisisModeProvider).isActive, isFalse);
      expect(find.byKey(const Key('global_crisis_mode_banner')), findsNothing);
    });
  });

  group('Faz V2-5: Çevrimdışı (Offline) QR Acil Sağlık Kartı Testleri', () {
    test('OfflineEmergencyCardStore kalıcılık ve QR payload üretimini doğrular',
        () {
      final store = OfflineEmergencyCardStore(inMemoryOnly: true);
      expect(store.hasSavedCard(), isFalse);
      expect(store.load(), isNull);

      final card = OfflineEmergencyCardData(
        fullName: 'Ayşe Yılmaz',
        bloodGroup: '0-',
        rareSubgroupLabel: 'Kell Negatif (K-)',
        allergies: 'Penisilin alerjisi',
        chronicConditions: const ['Yok'],
        regularMedications: 'Düzenli ilaç kullanımı yok',
        emergencyContactName: 'Mehmet Yılmaz',
        emergencyContactPhone: '0532 000 11 22',
        medicalNotes: 'Kan bağışçısı',
        updatedAt: DateTime(2026, 12, 21, 16, 0),
      );

      store.save(card);
      expect(store.hasSavedCard(), isTrue);

      final loaded = store.load();
      expect(loaded, isNotNull);
      expect(loaded!.fullName, 'Ayşe Yılmaz');
      expect(loaded.bloodGroup, '0-');
      expect(loaded.rareSubgroupLabel, 'Kell Negatif (K-)');
      expect(loaded.allergies, 'Penisilin alerjisi');
      expect(loaded.emergencyContactName, 'Mehmet Yılmaz');
      expect(loaded.emergencyContactPhone, '0532 000 11 22');

      final payload = loaded.toQrPayload();
      expect(payload, contains('AKB-ICE-V1'));
      expect(payload, contains('AD:Ayşe Yılmaz'));
      expect(payload, contains('KAN:0-'));
      expect(payload, contains('ALERJI:Penisilin alerjisi'));
      expect(payload, contains('ICE_TEL:0532 000 11 22'));

      store.clear();
      expect(store.hasSavedCard(), isFalse);
    });

    testWidgets(
        'OfflineEmergencyCardPage QR kodu, Çevrimdışı Hazır rozeti ve ICE bilgilerini gösterir',
        (tester) async {
      final card = OfflineEmergencyCardData(
        fullName: 'Kerem Demir',
        bloodGroup: 'A-',
        rareSubgroupLabel: 'Rh-null',
        allergies: 'Lateks alerjisi',
        chronicConditions: const ['Astım'],
        regularMedications: 'Salbutamol inhaler',
        emergencyContactName: 'Zeynep Demir',
        emergencyContactPhone: '0555 444 33 22',
        updatedAt: DateTime(2026, 12, 21, 18, 45),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OfflineEmergencyCardPage(card: card),
        ),
      );

      expect(find.byKey(const Key('offline_ready_badge')), findsOneWidget);
      expect(find.text('Çevrimdışı Hazır'), findsOneWidget);
      expect(find.byType(QrCodeBox), findsOneWidget);
      expect(find.text('Kerem Demir'), findsOneWidget);
      expect(find.text('A-'), findsOneWidget);
      expect(find.text('Lateks alerjisi'), findsOneWidget);
      expect(find.text('Astım'), findsOneWidget);
      expect(find.textContaining('Zeynep Demir'), findsOneWidget);
    });

    testWidgets(
        'Giriş ekranı yerel kart kayıtlıysa tek dokunuşla Acil Sağlık Kartını açar',
        (tester) async {
      final testStore = OfflineEmergencyCardStore(inMemoryOnly: true);
      testStore.save(
        OfflineEmergencyCardData(
          fullName: 'Selin Kaya',
          bloodGroup: 'B-',
          rareSubgroupLabel: 'Standart',
          allergies: 'Bilinen alerji yok',
          chronicConditions: const [],
          regularMedications: 'Düzenli ilaç kullanımı yok',
          emergencyContactName: 'Ali Kaya',
          emergencyContactPhone: '0533 111 22 33',
          updatedAt: DateTime(2026, 12, 21, 20, 0),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            offlineEmergencyCardStoreProvider.overrideWithValue(testStore),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AuthPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final quickBtn = find.byKey(const Key('auth_offline_emergency_card_btn'));
      expect(quickBtn, findsOneWidget);
      expect(find.text('Çevrimdışı Acil Sağlık Kartını Aç'), findsOneWidget);

      await tester.ensureVisible(quickBtn);
      await tester.tap(quickBtn);
      await tester.pumpAndSettle();

      expect(find.byType(OfflineEmergencyCardPage), findsOneWidget);
      expect(find.text('Selin Kaya'), findsOneWidget);
      expect(find.byType(QrCodeBox), findsOneWidget);
    });
  });
}
