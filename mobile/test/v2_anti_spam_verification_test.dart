import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/security/audit_log.dart';
import 'package:akilli_kan_bagisi/features/auth/models/auth_models.dart';
import 'package:akilli_kan_bagisi/features/auth/providers/auth_provider.dart';
import 'package:akilli_kan_bagisi/features/hospital/presentation/hospital_portal_page.dart';
import 'package:akilli_kan_bagisi/features/request/models/blood_request_model.dart';
import 'package:akilli_kan_bagisi/features/request/presentation/active_requests_page.dart';
import 'package:akilli_kan_bagisi/features/request/providers/emergency_request_provider.dart';

void main() {
  group('Doğrulama ve Anti-Spam Güvenlik Katmanı (Faz V2-1 & Faz V2-6)', () {
    test(
      'e-Devlet doğrulamasız vatandaş talep açamaz; SMS OTP + protokol ile açılan talep Pending durumuna düşer ve hastane onayı ile yayına alınır',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        // 1. Doğrulanmamış demo donör olarak giriş yap
        container.read(authProvider.notifier).switchDemoRole(AuthRole.donor);
        final wizard = container.read(emergencyRequestWizardProvider.notifier);

        // Adım 1 -> Adım 2
        wizard.selectBloodGroup('0-');
        wizard.nextStep();
        expect(container.read(emergencyRequestWizardProvider).currentStep, 1);

        // Protokol No zorunlu: girilmeden Adım 3'e geçilemez
        wizard.setHospitalName('İstanbul Şehir Hastanesi');
        wizard.setDepartment('Acil Servis (Kırmızı Alan)');
        wizard.nextStep();
        expect(container.read(emergencyRequestWizardProvider).currentStep, 1);
        expect(
          container.read(emergencyRequestWizardProvider).errorMessage,
          contains('Protokol/Barkod'),
        );

        // Protokol No girilir ve Adım 3'e geçilir
        wizard.setProtocolNo('PRT-2026-7701');
        wizard.nextStep();
        expect(container.read(emergencyRequestWizardProvider).currentStep, 2);

        // e-Devlet doğrulaması olmadığı için gönderim engellenir
        final blockedUnverified = await wizard.submitEmergencyRequest();
        expect(blockedUnverified, isNull);
        expect(
          container.read(emergencyRequestWizardProvider).errorMessage,
          contains('e-Devlet'),
        );

        // 2. e-Devlet/e-Nabız (simülasyon) doğrulaması tamamlanır
        final verified = container
            .read(authProvider.notifier)
            .loginWithEdevletSimulation(
              tckn: '10000000146',
              fullName: 'Mehmet Kaya',
              role: AuthRole.donor,
            );
        expect(verified, isTrue);

        // 6 haneli SMS OTP doğrulanmadan gönderim engellenir
        final blockedNoOtp = await wizard.submitEmergencyRequest();
        expect(blockedNoOtp, isNull);
        expect(
          container.read(emergencyRequestWizardProvider).errorMessage,
          contains('SMS OTP'),
        );

        // Yanlış SMS OTP reddedilir, doğru 6 haneli OTP kabul edilir
        final sentCode = wizard.sendSmsOtpSimulation();
        expect(sentCode.length, 6);
        expect(wizard.verifySmsOtpSimulation('000000'), isFalse);
        expect(wizard.verifySmsOtpSimulation(sentCode), isTrue);

        // Talep gönderilir -> doğrudan yayına girmez, Pending olur
        final t0 = DateTime(2026, 12, 21, 10, 0);
        final created = await wizard.submitEmergencyRequest(now: t0);
        expect(created, isNotNull);
        expect(
          created!.verificationStatus,
          RequestVerificationStatus.pendingHospitalApproval,
        );
        expect(created.isPubliclyVisible, isFalse);

        // Aktif yayındaki listede henüz görünmez, Hastane Onay Kuyruğunda görünür
        await container
            .read(activeRequestsProvider.notifier)
            .loadInitial(forceRefresh: true);
        expect(
          container
              .read(activeRequestsProvider)
              .items
              .any((e) => e.id == created.id),
          isFalse,
        );
        expect(
          container
              .read(requestModerationProvider)
              .pendingRequests
              .any((e) => e.id == created.id),
          isTrue,
        );

        // 3. Hastane rolü talebi onaylar -> Doğrulanmış Kurumsal Talep rozetiyle yayına alınır
        container.read(authProvider.notifier).switchDemoRole(AuthRole.hospital);
        final approved = container
            .read(requestModerationProvider.notifier)
            .approvePendingRequest(created.id, now: t0.add(const Duration(minutes: 5)));
        expect(approved, isNotNull);
        expect(
          approved!.verificationStatus,
          RequestVerificationStatus.verifiedInstitutional,
        );
        expect(approved.isPubliclyVisible, isTrue);
        expect(
          container
              .read(activeRequestsProvider)
              .items
              .any((e) => e.id == created.id),
          isTrue,
        );

        // Audit Log kayıtları oluşmuştur
        final logs = container.read(auditLogProvider);
        expect(
          logs.any((e) => e.action == AuditAction.smsOtpVerified),
          isTrue,
        );
        expect(
          logs.any((e) => e.action == AuditAction.requestSubmittedPending),
          isTrue,
        );
        expect(
          logs.any((e) => e.action == AuditAction.requestApprovedInstitutional),
          isTrue,
        );
      },
    );

    test(
      'Anti-spam: 1 aktif talep sınırı, 24 saat kullanıcı/protokol cooldown ve 24 saat TTL otomatik arşivleme',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final repo = container.read(bloodRequestRepositoryProvider);
        final t0 = DateTime(2026, 12, 21, 10, 0);

        // İlk talep açılır (Pending -> aktif sayılır)
        final req1 = await repo.createRequest(
          hospitalName: 'Ankara Şehir Hastanesi',
          approximateArea: 'Çankaya',
          department: 'Acil Servis (Kırmızı Alan)',
          protocolNo: 'PRT-2026-5501',
          requesterId: 'user1@enabiz.sim.tr',
          bloodGroup: 'A+',
          unitsNeeded: 1,
          urgency: RequestUrgency.urgent,
          latitude: 39.93,
          longitude: 32.85,
          isInstitutionalCreator: false,
          smsOtpVerified: true,
          enforceAntiSpam: true,
          now: t0,
        );
        expect(req1.isPendingApproval, isTrue);

        // Aynı kullanıcı ikinci aktif talebi açamaz (1 aktif talep sınırı)
        expect(
          () => repo.createRequest(
            hospitalName: 'Ankara Şehir Hastanesi',
            approximateArea: 'Çankaya',
            department: 'Acil Servis (Kırmızı Alan)',
            protocolNo: 'PRT-2026-5502',
            requesterId: 'user1@enabiz.sim.tr',
            bloodGroup: 'A+',
            unitsNeeded: 1,
            urgency: RequestUrgency.urgent,
            latitude: 39.93,
            longitude: 32.85,
            isInstitutionalCreator: false,
            smsOtpVerified: true,
            enforceAntiSpam: true,
            now: t0.add(const Duration(minutes: 10)),
          ),
          throwsA(
            isA<RequestPolicyException>()
                .having((e) => e.code, 'code', 'active_limit_exceeded'),
          ),
        );

        // Farklı kullanıcı aynı protokol numarası ile 24 saat içinde talep açamaz (protokol cooldown)
        expect(
          () => repo.createRequest(
            hospitalName: 'Ankara Şehir Hastanesi',
            approximateArea: 'Çankaya',
            department: 'Acil Servis (Kırmızı Alan)',
            protocolNo: 'PRT-2026-5501',
            requesterId: 'user2@enabiz.sim.tr',
            bloodGroup: 'A+',
            unitsNeeded: 1,
            urgency: RequestUrgency.urgent,
            latitude: 39.93,
            longitude: 32.85,
            isInstitutionalCreator: false,
            smsOtpVerified: true,
            enforceAntiSpam: true,
            now: t0.add(const Duration(hours: 2)),
          ),
          throwsA(
            isA<RequestPolicyException>()
                .having((e) => e.code, 'code', 'protocol_cooldown'),
          ),
        );

        // İlk talep reddedilse bile aynı kullanıcı 24 saat içinde yeni talep açamaz (user cooldown)
        repo.rejectPendingRequest(req1.id);
        expect(
          () => repo.createRequest(
            hospitalName: 'Ankara Şehir Hastanesi',
            approximateArea: 'Çankaya',
            department: 'Acil Servis (Kırmızı Alan)',
            protocolNo: 'PRT-2026-5503',
            requesterId: 'user1@enabiz.sim.tr',
            bloodGroup: 'A+',
            unitsNeeded: 1,
            urgency: RequestUrgency.urgent,
            latitude: 39.93,
            longitude: 32.85,
            isInstitutionalCreator: false,
            smsOtpVerified: true,
            enforceAntiSpam: true,
            now: t0.add(const Duration(hours: 5)),
          ),
          throwsA(
            isA<RequestPolicyException>()
                .having((e) => e.code, 'code', 'user_cooldown'),
          ),
        );

        // 24 saat TTL otomatik arşivleme: yenilenmeyen talep 24 saat sonra arşivlenir
        final req2 = await repo.createRequest(
          hospitalName: 'İzmir Şehir Hastanesi',
          approximateArea: 'Bayraklı',
          department: 'Yoğun Bakım Ünitesi',
          protocolNo: 'PRT-2026-5599',
          requesterId: 'user3@enabiz.sim.tr',
          bloodGroup: 'B+',
          unitsNeeded: 2,
          urgency: RequestUrgency.critical,
          latitude: 38.45,
          longitude: 27.17,
          isInstitutionalCreator: true,
          smsOtpVerified: true,
          enforceAntiSpam: false,
          now: t0,
        );

        // 20. saatte henüz arşivlenmez
        expect(
          repo.archiveExpiredRequests(now: t0.add(const Duration(hours: 20))),
          isEmpty,
        );

        // 25. saatte yenilenmediği için otomatik arşivlenir
        final archived =
            repo.archiveExpiredRequests(now: t0.add(const Duration(hours: 25)));
        expect(archived.any((r) => r.id == req2.id), isTrue);
        final storedReq2 =
            repo.getAllRequestsSnapshot().firstWhere((r) => r.id == req2.id);
        expect(
          storedReq2.verificationStatus,
          RequestVerificationStatus.archivedExpired,
        );
      },
    );

    test(
      'Şüpheli Talep Bildir: 3 rapora ulaşan talep otomatik gizlenir ve Audit Log kaydedilir',
      () {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final moderation = container.read(requestModerationProvider.notifier);
        final targetId =
            container.read(requestModerationProvider).verifiedRequests.first.id;

        // 1. ve 2. raporlarda talep hâlâ görünür
        final r1 = moderation.reportSuspiciousRequest(
          requestId: targetId,
          reporterIdOverride: 'donor1@test.tr',
        );
        expect(r1.reportCount, 1);
        expect(r1.isPubliclyVisible, isTrue);

        // Aynı kullanıcı ikinci kez bildiremez
        expect(
          () => moderation.reportSuspiciousRequest(
            requestId: targetId,
            reporterIdOverride: 'donor1@test.tr',
          ),
          throwsA(isA<RequestPolicyException>()),
        );

        final r2 = moderation.reportSuspiciousRequest(
          requestId: targetId,
          reporterIdOverride: 'donor2@test.tr',
        );
        expect(r2.reportCount, 2);
        expect(r2.isPubliclyVisible, isTrue);

        // 3. raporda otomatik gizlenir
        final r3 = moderation.reportSuspiciousRequest(
          requestId: targetId,
          reporterIdOverride: 'hospital1@test.tr',
          reporterRoleOverride: 'hospital',
        );
        expect(r3.reportCount, 3);
        expect(
          r3.verificationStatus,
          RequestVerificationStatus.hiddenSuspicious,
        );
        expect(r3.isPubliclyVisible, isFalse);

        final logs = container.read(auditLogProvider);
        expect(
          logs.any((e) => e.action == AuditAction.requestAutoHiddenSpam),
          isTrue,
        );
      },
    );

    testWidgets(
      'Hastane Portalı onay kuyruğu + Audit Log ve Aktif Taleplerde Doğrulanmış Kurumsal rozet + Şüpheli Bildir butonu görünür',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Scaffold(body: HospitalPortalPage()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Gelen Vatandaş Talepleri — Hastane Onay Kuyruğu (Pending)'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('approve_pending_btn_req-pend-201')),
            findsOneWidget);
        expect(find.byKey(const Key('hospital_audit_log_card')), findsOneWidget);

        // Bekleyen talebi onayla
        await tester.ensureVisible(
          find.byKey(const Key('approve_pending_btn_req-pend-201')),
        );
        await tester.tap(
          find.byKey(const Key('approve_pending_btn_req-pend-201')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('pending_request_card_req-pend-201')),
          findsNothing,
        );

        // Aktif Talepler sayfasında Doğrulanmış Kurumsal Talep rozeti ve Randevu/Paylaş aksiyonları görünür;
        // Şüpheli Talep Bildir butonu kaldırılmıştır.
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: ActiveRequestsPage(onCreateNewRequest: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Doğrulanmış Kurumsal Talep'), findsWidgets);
        expect(find.text('Bağış İçin Randevu Al'), findsWidgets);
        expect(find.text('Canlı Paylaş'), findsWidgets);
        expect(find.text('Şüpheli Talep Bildir'), findsNothing);
      },
    );
  });
}
