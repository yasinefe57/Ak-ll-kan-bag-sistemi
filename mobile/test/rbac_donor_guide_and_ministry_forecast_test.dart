import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/l10n/app_localizations.dart';
import 'package:akilli_kan_bagisi/core/theme/app_theme.dart';
import 'package:akilli_kan_bagisi/features/auth/models/auth_models.dart';
import 'package:akilli_kan_bagisi/features/auth/providers/auth_provider.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/presentation/blood_stock_and_guide_page.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/presentation/donor_guide_page.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/providers/blood_bank_provider.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/widgets/center_queue_panel.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/widgets/stock_forecast_chart.dart';
import 'package:akilli_kan_bagisi/features/home/home_page.dart';
import 'package:akilli_kan_bagisi/features/map/presentation/live_map_page.dart';
import 'package:akilli_kan_bagisi/features/map/providers/map_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/presentation/ministry_command_page.dart';
import 'package:akilli_kan_bagisi/features/ministry/presentation/ministry_stock_analytics_page.dart';

void main() {
  group('RBAC Ayrımı: Bağış Rehberi & İhtiyaç, Kan Merkezleri, Bakanlık AI Tahmini', () {
    test('Sol menü sekmesi adları rol bazlı ayrıldı', () {
      const tr = AppLocalizations(AppLanguage.tr);
      expect(tr.t('nav_stock'), 'Bağış Rehberi & İhtiyaç');
      expect(tr.t('nav_stock_short'), 'Rehber');
      expect(tr.t('nav_ministry_stock'), 'Ulusal Stok & AI Tahmin');
      expect(tr.t('nav_ministry_stock_short'), 'Stok & AI');
      expect(AuthRole.fromApi('ministry').isMinistry, isTrue);
    });

    testWidgets(
        'Bağışçı ekranı sade ihtiyaç kartları ve rehber gösterir; AI tahmin, sıra ve yüzde içermez',
        (tester) async {
      var wentToRequests = false;
      var wentToCenters = false;

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(authProvider.notifier).state = const AuthState(
        user: AuthUser(
          email: 'donor@kanbagisi.org',
          fullName: 'Örnek Bağışçı',
          role: AuthRole.donor,
          accessToken: 'test-donor-token',
          bloodGroup: '0-',
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: BloodStockAndGuidePage(
                onShowCenters: () => wentToCenters = true,
                onStartEmergencyRequest: () {},
                onShowEmergencyRequests: () => wentToRequests = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Başlık ve halka açık sade durum kartları
      expect(find.text('Bağış Rehberi & İhtiyaç Durumu'), findsOneWidget);
      expect(find.text('Halka Açık İhtiyaç Durumu'), findsOneWidget);
      expect(find.text('Acil İhtiyaç'), findsWidgets);
      expect(find.text('Düşük'), findsWidgets);
      expect(find.text('Normal'), findsWidgets);

      // Kendi kan grubu (0-) kartında özel vurgu ve randevu aksiyonu
      expect(find.text('Sizin Kan Grubunuz'), findsOneWidget);
      expect(find.text('Bağışınız hayat kurtarabilir'), findsOneWidget);
      expect(find.byKey(const Key('own_group_book_action_0-')), findsOneWidget);
      expect(find.text('Hemen Randevu Al'), findsOneWidget);

      // Diğer 7 kartta Destek Ol kaldırılmış, Çevrenle Paylaş ve paylaşım metni var
      expect(find.text('Destek Ol'), findsNothing);
      expect(
        find.text('Bu kan grubundaki yakınlarınıza duyurabilirsiniz'),
        findsNWidgets(7),
      );
      expect(find.text('Çevrenle Paylaş'), findsNWidgets(7));
      expect(find.byKey(const Key('rbc_compatible_badge_A+')), findsOneWidget);

      // Kaldırılan operasyonel/yönetimsel bileşenler bulunmamalı
      expect(find.byType(StockForecastSection), findsNothing);
      expect(find.byType(CenterQueuePanel), findsNothing);
      expect(find.text('AI Stok Tükenme Tahmini'), findsNothing);
      expect(find.text('Canlı Merkez Yoğunluğu & Online Sıra'), findsNothing);
      expect(find.text('%18'), findsNothing);
      expect(find.textContaining('-%'), findsNothing);
      expect(find.textContaining('Günlük ihtiyaç:'), findsNothing);

      // Bağışçı rehberi bölümleri bulunmalı
      expect(find.text('Kan Grubu Uyumluluk Tablosu'), findsOneWidget);
      expect(find.text('Kimler Kan Verebilir?'), findsOneWidget);
      expect(find.text('Bağış Öncesi Dikkat Edilecekler'), findsOneWidget);
      expect(find.text('Bağış Sonrası Dikkat Edilecekler'), findsOneWidget);

      // Kendi kan grubu kartına tıklandığında acil taleplere yönlendirme
      await tester.tap(find.byKey(const Key('public_need_card_0-')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('blood_need_sheet_requests_0-')));
      await tester.pumpAndSettle();
      expect(wentToRequests, isTrue);

      // Tekrar tıklayıp randevu / kan merkezlerine yönlendirme
      await tester.tap(find.byKey(const Key('public_need_card_0-')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('blood_need_sheet_centers_0-')));
      await tester.pumpAndSettle();
      expect(wentToCenters, isTrue);
    });

    testWidgets('StockForecastSection yalnızca MINISTRY rolüne render edilir',
        (tester) async {
      final stocks = BloodBankNotifier().state.stocks;

      // Donor rolü -> kesinlikle gizli
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StockForecastSection(
              stocks: stocks,
              actorRole: 'donor',
            ),
          ),
        ),
      );
      expect(find.text('AI Stok Tükenme Tahmini'), findsNothing);

      // Hospital rolü -> kesinlikle gizli
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StockForecastSection(
              stocks: stocks,
              actorRole: 'hospital',
            ),
          ),
        ),
      );
      expect(find.text('AI Stok Tükenme Tahmini'), findsNothing);

      // Ministry rolü -> görünür
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: StockForecastSection(
                stocks: stocks,
                actorRole: 'ministry',
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('ministry_ai_stock_forecast_section')),
          findsOneWidget);
      expect(find.text('AI Stok Tükenme Tahmini'), findsOneWidget);
      expect(find.textContaining('acil çağrı ve takviye önerilir'),
          findsOneWidget);
    });

    testWidgets('Bakanlık Portalı AI Stok Tükenme Tahmini ve senkronize stok özetini içerir',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: MinistryCommandPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ministry_mode_stockForecast')),
          findsOneWidget);
      expect(find.byKey(const Key('ministry_command_stock_summary_card')),
          findsOneWidget);
      expect(find.text('Ulusal Kan Grubu Stok Özeti (8 Grup)'), findsOneWidget);
      expect(find.text('AI Stok Tükenme Tahmini'), findsOneWidget);
    });

    testWidgets(
        'MinistryStockAnalyticsPage gerçek stok yüzdeleri, ünite sayıları, bölge dağılımı ve AI tahmin gösterir; bağışçı metni içermez',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: MinistryStockAnalyticsPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ministry_stock_analytics_page')),
          findsOneWidget);
      expect(find.text('Ulusal Stok & AI Tahmin Merkezi'), findsOneWidget);
      expect(find.byType(StockForecastSection), findsOneWidget);
      expect(find.text('AI Stok Tükenme Tahmini'), findsOneWidget);
      expect(find.text('Gerçek Stok Seviyeleri (8 Kan Grubu)'), findsOneWidget);
      expect(find.text('Bölge Bazlı Stok Dağılımı'), findsOneWidget);

      // Gerçek operasyonel veriler görünmeli
      expect(find.text('%18'), findsWidgets);
      expect(find.text('%24'), findsWidgets);
      expect(find.textContaining('ünite'), findsWidgets);
      expect(find.textContaining('-%'), findsWidgets);
      expect(find.text('Kritik eşik altı (≤ %28)'), findsWidgets);
      expect(find.text('Marmara Bölgesi'), findsOneWidget);

      // Bağışçıya özel metin/buton kesinlikle bulunmamalı
      expect(find.text('Bağış Randevusu Al'), findsNothing);
      expect(find.text('Sizin Kan Grubunuz'), findsNothing);
      expect(find.text('Destek Ol'), findsNothing);
      expect(find.text('Bağışçı Rehberi'), findsNothing);
      expect(find.text('Halka Açık İhtiyaç Durumu'), findsNothing);
      expect(find.byType(DonorGuidePage), findsNothing);
    });

    testWidgets(
        'HomePage sol menüde MINISTRY rolü "Ulusal Stok & AI Tahmin", DONOR rolü "Bağış Rehberi & İhtiyaç" açar',
        (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // 1) MINISTRY (Bakanlık / Komuta) rolü
      container.read(authProvider.notifier).switchDemoRole(AuthRole.admin);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const HomePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ulusal Stok & AI Tahmin'), findsOneWidget);
      expect(find.text('Bağış Rehberi & İhtiyaç'), findsNothing);

      await tester.tap(find.text('Ulusal Stok & AI Tahmin'));
      await tester.pumpAndSettle();

      expect(find.byType(MinistryStockAnalyticsPage), findsOneWidget);
      expect(find.byType(DonorGuidePage), findsNothing);
      expect(find.text('Bağış Randevusu Al'), findsNothing);
      expect(find.text('Destek Ol'), findsNothing);

      // 2) DONOR (Bağışçı) rolüne geçiş
      container.read(authProvider.notifier).switchDemoRole(AuthRole.donor);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Bağış Rehberi & İhtiyaç'), findsOneWidget);
      expect(find.text('Ulusal Stok & AI Tahmin'), findsNothing);

      await tester.tap(find.text('Bağış Rehberi & İhtiyaç'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(DonorGuidePage), findsOneWidget);
      expect(find.byType(MinistryStockAnalyticsPage), findsNothing);
      expect(find.text('Halka Açık İhtiyaç Durumu'), findsOneWidget);
      expect(find.text('Bağış Randevusu Al'), findsOneWidget);
    });

    testWidgets(
        'Kan Merkezleri sayfası Canlı Merkez Yoğunluğu & Online Sıra modülünü doğrudan içerir',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.runAsync(
        () => container.read(liveMapProvider.notifier).loadMarkers(),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: LiveMapPage(
                onStartEmergencyRequest: ({
                  presetLocation,
                  presetHospitalName,
                  presetArea,
                }) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const Key('map_open_center_queue_btn')), findsOneWidget);
      expect(find.text('Canlı Merkez Yoğunluğu & Online Sıra'), findsOneWidget);

      await tester.tap(find.byKey(const Key('map_open_center_queue_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(CenterQueuePanel), findsOneWidget);
    });
  });
}
