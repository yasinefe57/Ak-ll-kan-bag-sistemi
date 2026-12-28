import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/constants/tr_provinces.dart';
import 'package:akilli_kan_bagisi/features/auth/models/auth_models.dart';
import 'package:akilli_kan_bagisi/features/auth/providers/auth_provider.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/providers/blood_bank_provider.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/services/center_queue_service.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/services/stock_forecast_service.dart';
import 'package:akilli_kan_bagisi/features/home/account_pages.dart';
import 'package:akilli_kan_bagisi/features/home/widgets/lite_mode_shell.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/autologous_donation_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/ministry_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/crisis_communication_service.dart';
import 'package:akilli_kan_bagisi/features/request/presentation/active_requests_page.dart';

void main() {
  group('1. Nadir Kan Grubu & Özel Vaka Otolog Kilidi Kategorileri', () {
    test('2 kategori ve 7 seçenek eksiksiz tanımlı olmalı', () {
      expect(kCategorizedRareAutologousBloodGroups.keys.toList(), const [
        'Türkiye\'de Nadir / Kritik Bulunan Gruplar',
        'Ultra-Nadir Fenotipler & Özel Vakalar',
      ]);
      expect(kRareCriticalStandardBloodGroups, const [
        '0 Rh- (Genel Verici - Kritik Stok)',
        'AB Rh- (Türkiye\'de En Nadir Standart Grup)',
        'B Rh- (Nadir Rh Negatif)',
        'A Rh- (Rh Negatif)',
      ]);
      expect(kUltraRarePhenotypeBloodGroups, const [
        '0- (Bombay Fenotipi - Oh)',
        'Rh-null (Altın Kan)',
        'Kell Negatif / Çoklu Antikor Pozitif',
      ]);
      expect(kRareAutologousBloodGroups.length, 7);
    });
  });

  group('2. Acil Talepler Ekranı RBAC Ayrımı', () {
    testWidgets('Hastane rolünde bağışçı uyarısı gizlenir, kendi ve diğer hastane aksiyonları ayrışır',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(authProvider.notifier).state = const AuthState(
        user: AuthUser(
          email: 'hospital@kanbagisi.org',
          fullName: 'Dr. Selin Arslan • İstanbul Şehir Hastanesi',
          role: AuthRole.hospital,
          accessToken: 'test-token',
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: ActiveRequestsPage(onCreateNewRequest: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Bağış İçin Randevu Al'), findsNothing);
      expect(find.textContaining('Bağış süreniz henüz dolmadı'), findsNothing);

      // Kendi hastanesi (İstanbul Şehir Hastanesi - req-106)
      expect(
        find.byKey(const Key('hospital_manage_request_btn_req-106')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('hospital_mark_fulfilled_btn_req-106')),
        findsOneWidget,
      );
      expect(find.text('Talebi Yönet'), findsOneWidget);
      expect(find.text('Karşılandı İşaretle'), findsOneWidget);

      // Başka hastane (İstanbul Tıp Fakültesi Hastanesi - req-101)
      expect(
        find.byKey(const Key('hospital_offer_transfer_btn_req-101')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('hospital_inter_share_btn_req-101')),
        findsOneWidget,
      );
      expect(find.text('Stoktan Transfer Teklif Et'), findsWidgets);
      expect(find.text('Kurumsal Paylaş'), findsWidgets);
    });

    testWidgets('Bakanlık rolünde bağışçı uyarısı gizlenir, komuta aksiyonları görünür',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(authProvider.notifier).state = const AuthState(
        user: AuthUser(
          email: 'komuta@saglik.gov.tr',
          fullName: 'Komuta Operatörü',
          role: AuthRole.admin,
          accessToken: 'test-token',
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: ActiveRequestsPage(onCreateNewRequest: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Bağış İçin Randevu Al'), findsNothing);
      expect(find.textContaining('Bağış süreniz henüz dolmadı'), findsNothing);
      expect(find.text('İller Arası Transfer Başlat'), findsWidgets);
      expect(find.text('Bölgesel Acil Çağrı Tetikle'), findsWidgets);
      expect(find.text('Öncelik Yükselt (Kritik)'), findsWidgets);
    });
  });

  group('4. AI Stok Tükenme Tahmini: 7 Coğrafi Bölge', () {
    test('Türkiye\'nin tam 7 coğrafi bölgesi tanımlı ve tahmin üretiyor', () {
      expect(
        StockForecastRegion.values.map((r) => r.label).toList(),
        const [
          'Marmara',
          'Ege',
          'Akdeniz',
          'İç Anadolu',
          'Karadeniz',
          'Doğu Anadolu',
          'Güneydoğu Anadolu',
        ],
      );

      final stocks = BloodBankNotifier().state.stocks;
      for (final region in StockForecastRegion.values) {
        final forecasts = StockForecastService.forecastAll(
          stocks,
          horizonDays: 7,
          region: region,
        );
        expect(forecasts.length, 8);
        expect(forecasts.every((f) => f.points.length == 8), isTrue);
      }
    });
  });

  group('5. 81 İl Eksiksiz Kapsam & Deterministik Veri', () {
    test('TR_PROVINCES tam 81 benzersiz il içerir ve tümü için stok/merkez/SMS üretir', () {
      expect(TR_PROVINCES.length, 81);
      expect(TR_PROVINCES.toSet().length, 81);
      expect(TR_PROVINCES.first, 'Adana');
      expect(TR_PROVINCES.last, 'Düzce');

      // MinistryCommandNotifier 81 ilin tamamını yüklemeli
      final ministryState = MinistryCommandNotifier().state;
      expect(ministryState.provinces.length, 81);

      // 7 bölgenin tamamı 81 ilde temsil edilmeli
      final representedRegions =
          ministryState.provinces.map((p) => p.region).toSet();
      expect(representedRegions, kTurkeySevenRegions.toSet());

      // Kriz İletişimi 81 il + Ulusal (81 İl) içermeli
      expect(CrisisCommunicationNotifier.provinces.length, 82);
      expect(
        CrisisCommunicationNotifier.provinces.first,
        kNationalAllProvincesOption,
      );

      // Her il için en az 1 kan merkezi ve > 0 tahmini SMS erişimi
      for (final province in TR_PROVINCES) {
        final centers = CenterQueueNotifier.centersForProvince(province);
        expect(centers, isNotEmpty, reason: '$province için kan merkezi eksik');
        expect(
          estimateSmsReachForProvince(province),
          greaterThan(0),
          reason: '$province için SMS erişimi 0 olmamalı',
        );
      }
    });
  });

  group('6. Profil Ekranı Rol Bazlı Ayrım', () {
    testWidgets('Hastane profili Kurumsal Hekim Profili gösterir, bağışçı alanlarını gizler',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(authProvider.notifier).state = const AuthState(
        user: AuthUser(
          email: 'hospital@kanbagisi.org',
          fullName: 'Dr. Selin Arslan • İstanbul Şehir Hastanesi',
          role: AuthRole.hospital,
          accessToken: 'test-token',
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: ProfilePage())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hospital_profile_view')), findsOneWidget);
      expect(find.text('KURUMSAL HEKİM PROFİLİ'), findsOneWidget);
      expect(find.text('Dr. Selin Arslan'), findsWidgets);
      expect(
        find.text('Acil Tıp • Transfüzyon Merkezi Sorumlusu'),
        findsWidgets,
      );
      expect(
        find.text('İstanbul Şehir Hastanesi (Başakşehir Yerleşkesi)'),
        findsOneWidget,
      );
      expect(find.text('IST-34-SH01'), findsOneWidget);
      expect(find.text('TR-HEK-****-4821'), findsOneWidget);
      expect(find.text('h***@kanbagisi.org'), findsOneWidget);
      expect(
        find.text('Hastane / Hekim (Doğrulanmış Kurumsal Yetkili)'),
        findsOneWidget,
      );

      // ListView alt kısmındaki istatistik ve güvenlik kartlarına kaydır
      await tester.scrollUntilVisible(
        find.text('e-İmza / 2FA Aktif • Cross-Match Laboratuvarı 7/24 Aktif'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Kurumsal Talep İstatistikleri'), findsOneWidget);
      expect(
        find.text('e-İmza / 2FA Aktif • Cross-Match Laboratuvarı 7/24 Aktif'),
        findsOneWidget,
      );

      // Bireysel bağışçı alanları tamamen gizli olmalı
      expect(find.text('Toplam Bağış'), findsNothing);
      expect(find.text('Kalan Bekleme Süresi'), findsNothing);
      expect(find.text('Bağışçı Güven Puanı'), findsNothing);
      expect(find.text('Randevuya Gelmeme (No-Show)'), findsNothing);
      expect(
        find.text('Kısıtlamayı ve No-Show Sayacını Sıfırla (Test)'),
        findsNothing,
      );
      expect(find.text('Tıbbi Uygunluk'), findsNothing);
      expect(find.text('Nadir Kan Alt Grubu'), findsNothing);
      expect(find.text('TÜRKÖK Kök Hücre'), findsNothing);
    });

    testWidgets('Bakanlık profili Kurumsal Komuta Hesabı gösterir, bağışçı alanlarını gizler',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(authProvider.notifier).state = const AuthState(
        user: AuthUser(
          email: 'komuta@saglik.gov.tr',
          fullName: 'Nöbetçi Amir',
          role: AuthRole.admin,
          accessToken: 'test-token',
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: ProfilePage())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ministry_profile_view')), findsOneWidget);
      expect(find.text('KURUMSAL KOMUTA HESABI'), findsOneWidget);
      expect(find.text('Ulusal Kan Komuta Merkezi'), findsWidgets);
      expect(find.text('Ulusal - 81 İl / Tam Yetki'), findsOneWidget);
      expect(find.text('2FA / Zero-Trust Aktif'), findsOneWidget);
      expect(find.byKey(const Key('ministry_access_log_card')), findsOneWidget);
      expect(find.text('Toplam Bağış'), findsNothing);
      expect(find.text('Kalan Bekleme Süresi'), findsNothing);
      expect(find.text('Bağışçı Güven Puanı'), findsNothing);
      expect(find.text('TÜRKÖK Kök Hücre'), findsNothing);
    });

    testWidgets('Lite Modu tüm rollerde doğru sekmeleri gösterir', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(authProvider.notifier).state = const AuthState(
        user: AuthUser(
          email: 'komuta@saglik.gov.tr',
          fullName: 'Komuta',
          role: AuthRole.admin,
          accessToken: 'tok',
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: LiteModeShell())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kritik Stok Alarmları'), findsOneWidget);
      expect(find.text('Acil Seferberlik / SMS'), findsOneWidget);
      expect(find.text('Hızlı Transfer Onayı'), findsOneWidget);
    });
  });
}
