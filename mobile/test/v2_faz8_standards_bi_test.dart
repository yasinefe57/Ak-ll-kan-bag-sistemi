import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/security/audit_log.dart';
import 'package:akilli_kan_bagisi/features/auth/models/auth_models.dart';
import 'package:akilli_kan_bagisi/features/auth/providers/auth_provider.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/models/blood_bank_models.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/services/ics_calendar_builder.dart';
import 'package:akilli_kan_bagisi/features/blood_bank/widgets/appointment_prep_card.dart';
import 'package:akilli_kan_bagisi/features/donor/widgets/official_medal_progress_card.dart';
import 'package:akilli_kan_bagisi/features/health_record/models/health_record_models.dart';
import 'package:akilli_kan_bagisi/features/health_record/services/kvkk_portability_service.dart';
import 'package:akilli_kan_bagisi/features/health_record/widgets/kvkk_portability_card.dart';
import 'package:akilli_kan_bagisi/features/hemovigilance/services/isbt128_service.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/fefo_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/models/hospital_models.dart';
import 'package:akilli_kan_bagisi/features/hospital/providers/hospital_provider.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/fefo_transfer_engine.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/system_health_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/providers/system_health_provider.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/bi_report_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/system_health_panel.dart';

void main() {
  group('Faz V2-8: ISBT 128, FEFO, BI, e-İmza, DevOps, KVKK ve Madalya', () {
    test('ISBT 128 barkod üretimi ve ISO 7064 doğrulaması çalışır', () {
      final unit = Isbt128Service.generate(
        centerCode: '3401',
        collectedAt: DateTime(2026, 12, 1),
        sequence: 10412,
        bloodGroup: '0-',
      );

      final valid = Isbt128Service.validate(unit.fullPayload);
      expect(valid.isValid, isTrue);
      expect(valid.normalizedDin, unit.dinWithCheck);
      expect(valid.detectedBloodGroup, '0-');

      final tampered = '${unit.din}Z';
      final invalid = Isbt128Service.validate(tampered);
      expect(invalid.isValid, isFalse);
    });

    test('FEFO sıralama en yakın SKT üniteyi öne alır ve acil transfer önerir', () {
      final now = DateTime(2026, 12, 22);
      final uFar = HospitalFefoUnit(
        id: 'u-far',
        isbtUnit: Isbt128Service.generate(
          collectedAt: now,
          sequence: 1,
          bloodGroup: 'A+',
        ),
        componentType: BloodComponentShelfType.eritrosit,
        bloodGroup: 'A+',
        expiresAt: now.add(const Duration(days: 30)),
      );
      final uNear = HospitalFefoUnit(
        id: 'u-near',
        isbtUnit: Isbt128Service.generate(
          collectedAt: now.subtract(const Duration(days: 4)),
          sequence: 2,
          bloodGroup: '0-',
          productCode: BloodComponentShelfType.trombosit.isbtProductCode,
        ),
        componentType: BloodComponentShelfType.trombosit,
        bloodGroup: '0-',
        expiresAt: now.add(const Duration(days: 1)),
      );

      final sorted = FefoTransferEngine.sortFefo([uFar, uNear]);
      expect(sorted.first.id, 'u-near');
      expect(uNear.isFireRiskAt(now), isTrue);
      expect(uFar.isFireRiskAt(now), isFalse);

      final suggestions = FefoTransferEngine.suggestTransfers(
        inventory: [uFar, uNear],
        nearbyHospitals: const [
          NearbyHospitalDemand(
            hospitalId: 'h2',
            hospitalName: 'Kartal Şehir Hastanesi',
            district: 'Kartal',
            distanceKm: 6.2,
            urgentBloodGroups: ['0-'],
            neededUnits: 3,
          ),
        ],
        now: now,
      );
      expect(suggestions.length, 1);
      expect(suggestions.first.targetHospital.hospitalName,
          'Kartal Şehir Hastanesi');
    });

    test('BI Rapor PDF/CSV üretimi ve 5070 sayılı kanun e-İmza damgası çalışır', () {
      final summary = BiReportService.generateSummary(
        institutionName: 'İstanbul Şehir Hastanesi',
        period: BiReportPeriod.monthly,
      );
      final pdfBytes = BiReportService.buildPdfBytes(summary);
      final pdfStr = ascii.decode(pdfBytes, allowInvalid: true);
      expect(pdfStr.startsWith('%PDF-1.4'), isTrue);
      expect(pdfStr.contains('%%EOF'), isTrue);

      final csvBytes = BiReportService.buildCsvBytes(summary);
      expect(csvBytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final stamp = container
          .read(hospitalPortalProvider.notifier)
          .applyElectronicSignature(
            'ord-101',
            doctorName: 'Dr. Elif Kaya',
            newStatus: CrossMatchStatus.readyForTransfusion,
          );
      expect(stamp.stampText, contains('5070 Sayılı Kanun'));
      expect(stamp.stampText, contains('Dr. Elif Kaya'));
      final updatedOrder = container
          .read(hospitalPortalProvider)
          .orders
          .firstWhere((o) => o.id == 'ord-101');
      expect(updatedOrder.crossMatchStatus, CrossMatchStatus.readyForTransfusion);
      expect(updatedOrder.eSignature, isNotNull);
    });

    test('DevOps Sistem Sağlığı kesinti simülasyonu ve KVKK JSON/PDF üretir', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      container
          .read(systemHealthProvider.notifier)
          .toggleIncidentSimulation('enabiz');
      final enabiz = container
          .read(systemHealthProvider)
          .firstWhere((s) => s.id == 'enabiz');
      expect(enabiz.status, IntegrationStatus.outage);

      final jsonBytes = KvkkPortabilityService.buildJsonBytes(
        fullName: 'Ayşe Demir',
        bloodGroup: 'A+',
        totalDonations: 12,
        emergencyCard: const EmergencyHealthCard(
          allergies: 'Yok',
          regularMedications: 'Yok',
          emergencyContactName: 'Ali Demir',
          emergencyContactPhone: '05551112233',
          medicalNotes: '',
        ),
        history: const [],
        serologyTests: const [],
      );
      final decoded = jsonDecode(utf8.decode(jsonBytes)) as Map<String, dynamic>;
      expect(decoded['profile']['blood_group'], 'A+');
    });

    testWidgets('DevOps paneli RBAC korumalıdır, Madalya ve .ics/Hazırlık listesi render edilir',
        (tester) async {
      final apt = DonationAppointment(
        id: 'apt-1',
        code: 'KB-9921',
        centerName: 'Kadıköy Kızılay Kan Merkezi',
        approximateArea: 'Kadıköy / İstanbul',
        date: DateTime(2026, 12, 25),
        timeSlot: '11:00',
        bloodGroup: '0-',
      );
      final ics = IcsCalendarBuilder.buildIcsContent(apt);
      expect(ics, contains('BEGIN:VCALENDAR'));
      expect(ics, contains('BEGIN:VEVENT'));
      expect(ics, contains('KB-9921'));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const OfficialMedalProgressCard(totalDonations: 12),
                    AppointmentPrepCard(appointment: apt),
                    const KvkkPortabilityCard(),
                    const SystemHealthPanel(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('12 / 45 Bağış'), findsOneWidget);
      expect(find.text('25. Gümüş Madalya'), findsOneWidget);

      await tester.tap(find.byKey(const Key('prep_checklist_toggle_apt-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('prep_item_apt-1_0')));
      await tester.pumpAndSettle();
      expect(find.text('Hazırlık Kontrol Listesi (1/5)'), findsOneWidget);

      // KVKK hesap dondurma diyaloğu ve audit log
      final freezeBtn = find.byKey(const Key('kvkk_freeze_account_btn'));
      await tester.ensureVisible(freezeBtn);
      await tester.pumpAndSettle();
      await tester.tap(freezeBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('kvkk_confirm_freeze_btn')));
      await tester.pumpAndSettle();

      final element = tester.element(find.byType(KvkkPortabilityCard));
      final container = ProviderScope.containerOf(element);
      final logs = container.read(auditLogProvider);
      expect(
        logs.any((l) => l.action == AuditAction.accountFreezeRequested),
        isTrue,
      );

      // RBAC: donor rolünde SystemHealthPanel erişimi engeller
      container.read(authProvider.notifier).switchDemoRole(AuthRole.donor);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('yalnızca Bakanlık / Komuta Merkezi yetkisine açıktır'),
        findsOneWidget,
      );
    });
  });
}
