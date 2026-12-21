import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/security/privacy_masker.dart';
import 'package:akilli_kan_bagisi/features/auth/models/auth_models.dart';
import 'package:akilli_kan_bagisi/features/auth/providers/auth_provider.dart';
import 'package:akilli_kan_bagisi/features/health_record/presentation/health_record_page.dart';
import 'package:akilli_kan_bagisi/features/health_record/providers/health_record_provider.dart';
import 'package:akilli_kan_bagisi/features/home/account_pages.dart';
import 'package:akilli_kan_bagisi/features/hospital/presentation/hospital_portal_page.dart';
import 'package:akilli_kan_bagisi/features/ministry/presentation/ministry_command_page.dart';
import 'package:akilli_kan_bagisi/main.dart';

void main() {
  group('Faz V2-6 — PrivacyMasker, e-Devlet/e-Nabız ve RBAC Güvenliği', () {
    test('PrivacyMasker tüm KVKK veri tiplerini tutarlı şekilde maskeler', () {
      expect(PrivacyMasker.maskName('Ahmet Yılmaz'), 'A*** Y***');
      expect(PrivacyMasker.maskName('  zeynep   kaya '), 'Z*** K***');
      expect(PrivacyMasker.maskName(''), '***');

      expect(PrivacyMasker.maskPhone('0532 123 45 67'), '05** *** ** 67');
      expect(PrivacyMasker.maskPhone('05551112242'), '05** *** ** 42');
      expect(PrivacyMasker.maskPhone('12'), '****');

      expect(PrivacyMasker.maskProtocolNo('PRT-2026-8412'), 'PRT-****-8412');
      expect(PrivacyMasker.maskProtocolNo('prt-2026-9901'), 'PRT-****-9901');

      expect(
        PrivacyMasker.maskEmail('ahmet.yilmaz@example.com'),
        'a***@example.com',
      );
      expect(PrivacyMasker.maskEmail('gecersiz'), '***');

      expect(PrivacyMasker.maskTckn('10000000146'), '10*******46');
      expect(PrivacyMasker.isValidTurkishId('10000000146'), isTrue);
      expect(PrivacyMasker.isValidTurkishId('00000000146'), isFalse);
      expect(PrivacyMasker.isValidTurkishId('12345678900'), isFalse);
      expect(PrivacyMasker.isValidTurkishId('12345'), isFalse);
    });

    testWidgets(
      'e-Devlet / e-Nabız 2 adımlı giriş simülasyonu doğrulanmış rozet ile oturum açar',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: AkilliKanBagisiApp(),
          ),
        );

        final edevletBtn = find.byKey(const Key('edevlet_login_button'));
        expect(edevletBtn, findsOneWidget);
        await tester.ensureVisible(edevletBtn);
        await tester.tap(edevletBtn);
        await tester.pumpAndSettle();

        // Geçersiz TCKN engellenir
        await tester.enterText(
          find.byKey(const Key('edevlet_tckn_field')),
          '12345678900',
        );
        final step1Continue = find.byKey(const Key('edevlet_step1_continue_btn'));
        await tester.ensureVisible(step1Continue);
        await tester.tap(step1Continue);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('edevlet_sms_field')), findsNothing);

        // Örnek geçerli TCKN doldur ve Adım 2'ye geç
        final fillDemoBtn = find.byKey(const Key('edevlet_fill_demo_tckn_btn'));
        await tester.ensureVisible(fillDemoBtn);
        await tester.tap(fillDemoBtn);
        await tester.pump();
        await tester.ensureVisible(step1Continue);
        await tester.tap(step1Continue);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('edevlet_sms_field')), findsOneWidget);
        expect(find.textContaining('10*******46'), findsOneWidget);

        // Yanlış SMS kodu engellenir
        await tester.enterText(
          find.byKey(const Key('edevlet_sms_field')),
          '111111',
        );
        final verifySubmitBtn = find.byKey(const Key('edevlet_verify_submit_btn'));
        await tester.ensureVisible(verifySubmitBtn);
        await tester.tap(verifySubmitBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('Doğrulama kodu eşleşmedi'), findsOneWidget);

        // Simülasyon SMS kodunu otomatik gir ve giriş yap
        final autofillSmsBtn = find.byKey(const Key('edevlet_autofill_sms_btn'));
        await tester.ensureVisible(autofillSmsBtn);
        await tester.tap(autofillSmsBtn);
        await tester.pump();
        await tester.ensureVisible(verifySubmitBtn);
        await tester.tap(verifySubmitBtn);
        await tester.pumpAndSettle();

        final element = tester.element(find.byType(Scaffold).first);
        final container = ProviderScope.containerOf(element);
        final user = container.read(authProvider).user;

        expect(user, isNotNull);
        expect(user!.isEdevletVerified, isTrue);
        expect(user.maskedTckn, '10*******46');
        expect(user.role, AuthRole.donor);

        // Profil ekranında doğrulanmış rozet ve KVKK maskeli T.C. görünür
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(body: ProfilePage()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('profile_edevlet_verified_badge')),
          findsOneWidget,
        );
        expect(find.textContaining('10*******46'), findsOneWidget);
      },
    );

    testWidgets(
      'Sağlık Dosyam e-Nabız tahlil senkronizasyonu yükleme sonrası hemogram ve serolojiyi günceller',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(body: HealthRecordPage()),
            ),
          ),
        );

        final syncBtn = find.byKey(const Key('enabiz_sync_button'));
        expect(syncBtn, findsOneWidget);
        expect(find.text('Ferritin'), findsNothing);

        await tester.ensureVisible(syncBtn);
        await tester.tap(syncBtn);
        await tester.pump();

        // Yükleme durumunda progress bar ve skeleton görünür
        expect(find.byKey(const Key('enabiz_sync_progress')), findsOneWidget);
        expect(find.byKey(const Key('enabiz_vitals_skeleton')), findsOneWidget);

        // Senkronizasyon tamamlanır
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('enabiz_last_sync_banner')), findsOneWidget);
        expect(find.text('Hematokrit (Htc)'), findsOneWidget);
        expect(find.text('Trombosit (PLT)'), findsOneWidget);
        expect(find.text('Ferritin'), findsOneWidget);
        expect(find.text('NAT Tarama (HBV/HCV/HIV)'), findsOneWidget);

        final element = tester.element(find.byType(HealthRecordPage));
        final container = ProviderScope.containerOf(element);
        expect(container.read(healthRecordProvider).lastEnabizSyncAt, isNotNull);
      },
    );

    testWidgets(
      'RBAC sınırı: Donör rolü Hastane Portalı ve Bakanlık Komuta aksiyonlarına erişemez',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: AkilliKanBagisiApp(),
          ),
        );

        // Donör olarak giriş yap
        await tester.ensureVisible(find.byKey(const Key('demo_role_donor')));
        await tester.tap(find.byKey(const Key('demo_role_donor')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // Donör görünümünde Hastane veya Bakanlık portalları ve aksiyonları bulunmaz
        expect(find.byType(HospitalPortalPage), findsNothing);
        expect(find.byType(MinistryCommandPage), findsNothing);
        expect(find.text('Hastane Portalı'), findsNothing);
        expect(find.text('Ulusal Komuta'), findsNothing);
        expect(find.byKey(const Key('crisis_mode_toggle_btn')), findsNothing);
      },
    );
  });
}
