import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/network/api_client.dart';
import 'package:akilli_kan_bagisi/features/auth/presentation/auth_page.dart';
import 'package:akilli_kan_bagisi/features/auth/providers/auth_provider.dart';
import 'package:akilli_kan_bagisi/features/auth/repositories/auth_repository.dart';
import 'package:akilli_kan_bagisi/main.dart';

Dio _offlineDio() {
  final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:1'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        handler.reject(
          DioException.connectionError(
            requestOptions: options,
            reason: 'Çevrimdışı test ortamı',
          ),
        );
      },
    ),
  );
  return dio;
}

void main() {
  group('Kullanıcı Girişi ve Üye Olma Akışı', () {
    testWidgets(
      'Uygulama açılışta boş giriş ekranı ile başlar ve otomatik giriş yapmaz',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dioProvider.overrideWithValue(_offlineDio()),
            ],
            child: const AkilliKanBagisiApp(),
          ),
        );

        expect(find.byType(AuthPage), findsOneWidget);
        expect(find.text('Hesabınıza Giriş Yapın'), findsOneWidget);

        final emailField = tester.widget<TextFormField>(
          find.byKey(const Key('login_email_field')),
        );
        final passwordField = tester.widget<TextFormField>(
          find.byKey(const Key('login_password_field')),
        );
        expect(emailField.controller?.text, isEmpty);
        expect(passwordField.controller?.text, isEmpty);
      },
    );

    testWidgets(
      'Hatalı bilgilerle giriş denemesi Türkçe hata mesajı gösterir',
      (tester) async {
        final repo = AuthRepository(dio: _offlineDio());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(repo),
            ],
            child: const AkilliKanBagisiApp(),
          ),
        );

        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'yok@ornek.com',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'YanlisSifre1',
        );
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(find.byType(AuthPage), findsOneWidget);
        expect(find.textContaining('E-posta veya parola hatalı'), findsOneWidget);
      },
    );

    testWidgets(
      'Üye olma formu ile yeni hesap oluşturulur, oturum açılır ve çıkış yapılabilir',
      (tester) async {
        final repo = AuthRepository(dio: _offlineDio());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(repo),
            ],
            child: const AkilliKanBagisiApp(),
          ),
        );

        // Üye Ol sekmesine geç
        await tester.tap(find.text('Üye Ol').first);
        await tester.pumpAndSettle();
        expect(find.text('Yeni Hesap Oluşturun'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('register_name_field')),
          'Zeynep Kaya',
        );
        await tester.enterText(
          find.byKey(const Key('register_email_field')),
          'zeynep@kanbagisi.org',
        );
        await tester.enterText(
          find.byKey(const Key('register_password_field')),
          'GucluParola123!',
        );
        await tester.enterText(
          find.byKey(const Key('register_confirm_password_field')),
          'GucluParola123!',
        );

        // KVKK onay kutusunu işaretle
        await tester.ensureVisible(find.byKey(const Key('register_kvkk_checkbox')));
        await tester.tap(find.byKey(const Key('register_kvkk_checkbox')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('register_submit_button')));
        await tester.tap(find.byKey(const Key('register_submit_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Giriş ekranından çıkıp ana sayfaya geçtiğini doğrula
        expect(find.byType(AuthPage), findsNothing);

        // Yeni kayıtlı hesapla çıkış yapıp tekrar giriş yapılabildiğini doğrula
        final element = tester.element(find.byType(Scaffold).first);
        final container = ProviderScope.containerOf(element);
        expect(container.read(authProvider).user?.fullName, 'Zeynep Kaya');
        expect(container.read(authProvider).user?.email, 'zeynep@kanbagisi.org');

        container.read(authProvider.notifier).logout();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(AuthPage), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'zeynep@kanbagisi.org',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'GucluParola123!',
        );
        await tester.ensureVisible(find.byKey(const Key('login_submit_button')));
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(AuthPage), findsNothing);
        expect(container.read(authProvider).user?.fullName, 'Zeynep Kaya');
      },
    );

    for (final viewport in const [
      Size(360, 640),
      Size(390, 844),
      Size(1280, 800),
    ]) {
      testWidgets(
        'AuthPage ${viewport.width.toInt()}x${viewport.height.toInt()} ekranında taşmadan çalışır',
        (tester) async {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            const ProviderScope(
              child: MaterialApp(
                home: AuthPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.tap(find.text('Üye Ol').first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
