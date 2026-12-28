import 'package:akilli_kan_bagisi/core/security/audit_log.dart';
import 'package:akilli_kan_bagisi/core/security/input_sanitizer.dart';
import 'package:akilli_kan_bagisi/core/widgets/deferred_module_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Final Faz: Güvenlik & Performans Birim Testleri', () {
    test('InputSanitizer XSS etiketlerini, javascript protokolünü ve kontrol karakterlerini temizler', () {
      expect(
        InputSanitizer.sanitizeText('<script>alert(1)</script>Merhaba\x00'),
        'alert(1)Merhaba',
      );
      expect(
        InputSanitizer.sanitizeText('javascript:alert(1) Test'),
        'alert(1) Test',
      );
      expect(
        InputSanitizer.sanitizeSearchQuery('  İstanbul   <img src=x>  Merkez  '),
        'İstanbul Merkez',
      );
      expect(
        InputSanitizer.sanitizeCode(' tks-2026/<script>!99 '),
        'TKS-2026SCRIPT99',
      );
    });

    test('InputSanitizer T.C. Kimlik ve telefon numaralarını KVKK uyumlu maskeler', () {
      const raw = 'Hasta TCKN 10000000146 telefon 0532 123 45 67 onaylandı.';
      final masked = InputSanitizer.maskSensitiveInText(raw);
      expect(masked.contains('10000000146'), isFalse);
      expect(masked.contains('0532 123 45 67'), isFalse);
      expect(masked.contains('10*******46'), isTrue);
      expect(masked.contains('05** *** ** **'), isTrue);
    });

    test('AuditLogNotifier bellek sınırını (500) korur ve detaylardaki PII verisini maskeler', () {
      final notifier = AuditLogNotifier();
      notifier.record(
        action: AuditAction.requestSubmittedPending,
        actorName: 'Ahmet Yılmaz',
        actorRole: 'donor',
        targetId: 'REQ-1',
        detail: 'TCKN 10000000146 tel 0555 444 33 22 <script>x</script>',
      );
      expect(notifier.state.first.detail.contains('10000000146'), isFalse);
      expect(notifier.state.first.detail.contains('0555 444 33 22'), isFalse);
      expect(notifier.state.first.detail.contains('<script>'), isFalse);

      for (var i = 0; i < 520; i++) {
        notifier.record(
          action: AuditAction.requestRenewedTtl,
          actorName: 'Sistem',
          actorRole: 'system',
          targetId: 'REQ-$i',
          detail: 'TTL yenilendi $i',
        );
      }
      expect(notifier.state.length, AuditLogNotifier.maxEntries);
    });

    testWidgets('DeferredModuleLoader modülü bir kez yükler ve önbellekler', (tester) async {
      DeferredModuleLoader.resetCacheForTest();
      var loadCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DeferredModuleLoader(
              moduleKey: 'test_module_1',
              loadLibrary: () async {
                loadCalls++;
              },
              builder: (_) => const Text('Modül Yüklendi'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Modül Yüklendi'), findsOneWidget);
      expect(loadCalls, 1);

      // İkinci kez aynı moduleKey ile açıldığında loadLibrary tekrar çağrılmamalıdır
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DeferredModuleLoader(
              moduleKey: 'test_module_1',
              loadLibrary: () async {
                loadCalls++;
              },
              builder: (_) => const Text('Modül Önbellekten Yüklendi'),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Modül Önbellekten Yüklendi'), findsOneWidget);
      expect(loadCalls, 1);
    });
  });
}
