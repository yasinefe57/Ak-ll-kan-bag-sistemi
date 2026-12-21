import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/network/api_client.dart';
import 'package:akilli_kan_bagisi/core/theme/app_theme.dart';
import 'package:akilli_kan_bagisi/core/widgets/empty_state_card.dart';
import 'package:akilli_kan_bagisi/core/widgets/skeleton_widgets.dart';
import 'package:akilli_kan_bagisi/features/notifications/models/notification_models.dart';
import 'package:akilli_kan_bagisi/features/notifications/widgets/emergency_notification_card.dart';
import 'package:akilli_kan_bagisi/features/request/models/blood_request_model.dart';
import 'package:akilli_kan_bagisi/features/request/presentation/emergency_request_page.dart';

/// WCAG 2.1 göreli parlaklık ve kontrast oranı hesaplayıcı.
double _linearizeChannel(int channel) {
  final c = channel / 255.0;
  return c <= 0.03928
      ? c / 12.92
      : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  final r = _linearizeChannel(color.red);
  final g = _linearizeChannel(color.green);
  final b = _linearizeChannel(color.blue);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrastRatio(Color foreground, Color background) {
  final l1 = _relativeLuminance(foreground);
  final l2 = _relativeLuminance(background);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Faz 9 — Front-End Tasarım Kalitesi (Kontrast & 48x48 dp Dokunma Alanı)',
      () {
    test('AppTheme renk çiftleri WCAG AA (>= 4.5:1) kontrast oranını sağlar',
        () {
      expect(
        _contrastRatio(Colors.white, AppTheme.primaryRed),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(Colors.white, AppTheme.darkNavy),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppTheme.darkNavy, AppTheme.backgroundLight),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppTheme.darkNavy, AppTheme.surfaceWhite),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppTheme.slateMuted, AppTheme.surfaceWhite),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppTheme.primaryRed, AppTheme.surfaceWhite),
        greaterThanOrEqualTo(4.5),
      );
      expect(AppSpacing.minTouchTarget, greaterThanOrEqualTo(48.0));
    });

    testWidgets(
      'Eylem butonları en az 48x48 dp dokunma alanına sahiptir',
      (tester) async {
        final call = EmergencyCallNotification(
          id: 'notif-1',
          requestId: 'req-1',
          bloodGroup: '0-',
          urgency: RequestUrgency.critical,
          unitsNeeded: 2,
          hospitalName: 'İstanbul Eğitim ve Araştırma Hastanesi',
          approximateArea: 'Fatih Bölgesi',
          distanceKm: 1.8,
          receivedAt: DateTime(2026, 12, 19, 12, 0),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: EmergencyNotificationCard(
                item: call,
                isProcessing: false,
                onAccept: () {},
                onDecline: () {},
              ),
            ),
          ),
        );

        final acceptSize = tester.getSize(find.text('Kabul Et').first);
        expect(acceptSize.height, greaterThan(0));

        final elevatedSize =
            tester.getSize(find.byType(ElevatedButton).first);
        final outlinedSize =
            tester.getSize(find.byType(OutlinedButton).first);

        expect(elevatedSize.height, greaterThanOrEqualTo(48.0));
        expect(elevatedSize.width, greaterThanOrEqualTo(48.0));
        expect(outlinedSize.height, greaterThanOrEqualTo(48.0));
        expect(outlinedSize.width, greaterThanOrEqualTo(48.0));
      },
    );
  });

  group('Faz 9 — UX: Skeleton Screen, Empty State ve 2 Adımda Bağış Onayı', () {
    testWidgets('Skeleton Screen ve Empty State kartları sorunsuz render edilir',
        (tester) async {
      var actionTriggered = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: EmptyStateCard(
              icon: Icons.bloodtype_outlined,
              title: 'Henüz aktif talep yok',
              description: 'Yakınınızda yeni bir çağrı olduğunda burada görünür.',
              actionLabel: 'Haritayı Keşfet',
              onAction: () => actionTriggered = true,
            ),
          ),
        ),
      );

      expect(find.text('Henüz aktif talep yok'), findsOneWidget);
      await tester.tap(find.text('Haritayı Keşfet'));
      expect(actionTriggered, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: RequestListSkeleton(itemCount: 3),
          ),
        ),
      );
      expect(find.byType(SkeletonBox), findsWidgets);
    });

    testWidgets(
      'Bildirim kartında KVKK uyarısı görünür ve tek dokunuşla kabul tetiklenir',
      (tester) async {
        var accepted = false;
        var declined = false;

        final pendingCall = EmergencyCallNotification(
          id: 'notif-kvkk',
          requestId: 'req-kvkk',
          bloodGroup: 'A+',
          urgency: RequestUrgency.urgent,
          unitsNeeded: 1,
          hospitalName: 'Ankara Şehir Hastanesi',
          approximateArea: 'Çankaya Bölgesi',
          distanceKm: 3.2,
          receivedAt: DateTime(2026, 12, 19, 13, 0),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: EmergencyNotificationCard(
                item: pendingCall,
                isProcessing: false,
                onAccept: () => accepted = true,
                onDecline: () => declined = true,
              ),
            ),
          ),
        );

        expect(
          find.textContaining('KVKK: İletişim bilgileriniz yalnızca kabul'),
          findsOneWidget,
        );

        await tester.tap(find.text('Kabul Et'));
        expect(accepted, isTrue);
        expect(declined, isFalse);
      },
    );
  });

  group('Faz 9 — E2E: 3 Adımda Acil Kan Talebi ve Responsive Ekranlar', () {
    for (final viewport in const [
      Size(360, 640), // Küçük mobil ekran
      Size(390, 844), // Standart mobil ekran
      Size(768, 1024), // Tablet ekran
    ]) {
      testWidgets(
        'EmergencyRequestPage ${viewport.width.toInt()}x${viewport.height.toInt()} boyutunda taşmadan çalışır',
        (tester) async {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const EmergencyRequestPage(),
              ),
            ),
          );

          expect(find.text('3 Adımda Acil Kan Talebi'), findsOneWidget);
          expect(find.text('Devam Et (1/3)'), findsOneWidget);

          // Adım 1 -> Adım 2
          await tester.tap(find.text('Devam Et (1/3)'));
          await tester.pumpAndSettle();
          expect(find.text('Devam Et (2/3)'), findsOneWidget);

          // Adım 2: Zorunlu Hasta Protokol/Barkod Numarası girilip Adım 3'e geçilir
          final protocolField = find.byKey(const Key('request_protocol_field'));
          await tester.scrollUntilVisible(
            protocolField,
            150,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.enterText(protocolField, 'PRT-2026-9045');
          await tester.pump();
          await tester.tap(find.text('Devam Et (2/3)'));
          await tester.pumpAndSettle();
          expect(find.text('Hastane Onayına Gönder'), findsOneWidget);

          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Faz 9 — API İstemcisi ve Auth Yapılandırma Doğrulaması', () {
    test('dioProvider güvenli timeout ve JSON başlıklarıyla yapılandırılır', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final dio = container.read(dioProvider);
      expect(dio.options.connectTimeout, const Duration(seconds: 6));
      expect(dio.options.receiveTimeout, const Duration(seconds: 8));
      expect(dio.options.headers['Accept'], 'application/json');
      expect(dio.options.headers['Content-Type'], 'application/json');
    });
  });
}
