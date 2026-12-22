import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/features/donor/models/recovery_coach_models.dart';
import 'package:akilli_kan_bagisi/features/donor/services/platelet_vigil_service.dart';
import 'package:akilli_kan_bagisi/features/donor/widgets/platelet_vigil_calendar_panel.dart';
import 'package:akilli_kan_bagisi/features/donor/widgets/recovery_coach_card.dart';
import 'package:akilli_kan_bagisi/features/health_record/models/mini_checkup_models.dart';
import 'package:akilli_kan_bagisi/features/health_record/widgets/mini_checkup_card.dart';
import 'package:akilli_kan_bagisi/features/hospital/services/surgery_exchange_service.dart';
import 'package:akilli_kan_bagisi/features/request/models/blood_request_model.dart';
import 'package:akilli_kan_bagisi/features/request/models/live_share_models.dart';
import 'package:akilli_kan_bagisi/features/request/services/live_share_service.dart';
import 'package:akilli_kan_bagisi/features/request/widgets/live_share_card_sheet.dart';

void main() {
  group('Faz V2-13: Sosyal Etki, Canlı Paylaşım, Takas ve Toparlanma Koçu', () {
    test('Canlı Acil Paylaşım Kartı doluluk mesajı ve hedef dolunca otomatik KVKK gizleme', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final verifiedReq = BloodRequestItem(
        id: 'req-share-401',
        bloodGroup: '0-',
        urgency: RequestUrgency.critical,
        hospitalName: 'Ankara Şehir Hastanesi',
        department: 'Acil Servis',
        approximateArea: 'Çankaya, Ankara',
        latitude: 39.92,
        longitude: 32.85,
        unitsNeeded: 4,
        createdAt: DateTime.now(),
        verificationStatus: RequestVerificationStatus.verifiedInstitutional,
        protocolNo: 'PRT-2026-401',
      );

      final notifier = container.read(liveShareProvider.notifier);
      final card = notifier.getOrCreateCard(verifiedReq);

      expect(card.shareUrl, startsWith('https://kanbagisi.saglik.gov.tr/acil/'));
      expect(card.unitsNeeded, 4);
      expect(card.unitsFound, 3);
      expect(card.liveProgressHeadline, "4 üniteden 3'ü bulundu, son 1 ünite kaldı");
      expect(card.relativeContactVisible, isTrue);
      expect(card.locationDetailVisible, isTrue);

      // Son 1 ünite bulunduğunda talep otomatik kapanır ve iletişim/konum gizlenir.
      final closed = notifier.recordUnitFound(verifiedReq.id);
      expect(closed.isFulfilled, isTrue);
      expect(closed.status, LiveShareStatus.fulfilled);
      expect(closed.liveProgressHeadline, 'İhtiyaç Karşılandı — Artık Aramayın');
      expect(closed.relativeContactVisible, isFalse);
      expect(closed.locationDetailVisible, isFalse);
      expect(closed.maskedContactPhone, isNull);
      expect(closed.maskedContactName, isNull);
    });

    test('Hastane onaylı olmayan talep için canlı paylaşım kartı üretilemez', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final pendingReq = BloodRequestItem(
        id: 'req-pending-1',
        bloodGroup: 'A+',
        urgency: RequestUrgency.urgent,
        hospitalName: 'Test Hastanesi',
        department: 'Servis',
        approximateArea: 'Ankara',
        latitude: 39.92,
        longitude: 32.85,
        unitsNeeded: 2,
        createdAt: DateTime.now(),
        verificationStatus: RequestVerificationStatus.pendingHospitalApproval,
      );

      expect(
        () => container.read(liveShareProvider.notifier).getOrCreateCard(pendingReq),
        throwsStateError,
      );
    });

    testWidgets('Canlı Paylaşım Kartı UI: son 1 ünite -> tamamlanınca gizleme mührü',
        (tester) async {
      final verifiedReq = BloodRequestItem(
        id: 'req-ui-101',
        bloodGroup: 'A-',
        urgency: RequestUrgency.critical,
        hospitalName: 'Hacettepe Üniversitesi Hastanesi',
        department: 'Kalp Cerrahisi',
        approximateArea: 'Sıhhiye, Ankara',
        latitude: 39.93,
        longitude: 32.86,
        unitsNeeded: 4,
        createdAt: DateTime.now(),
        verificationStatus: RequestVerificationStatus.verifiedInstitutional,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => Center(
                  child: ElevatedButton(
                    onPressed: () => showLiveShareCardSheet(
                      context,
                      ref,
                      item: verifiedReq,
                    ),
                    child: const Text('Aç'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Aç'));
      await tester.pumpAndSettle();

      expect(find.text("4 üniteden 3'ü bulundu, son 1 ünite kaldı"), findsOneWidget);
      expect(find.byKey(const Key('live_share_contact_visible')), findsOneWidget);

      final simBtn = find.byKey(const Key('live_share_simulate_unit_btn'));
      await tester.ensureVisible(simBtn);
      await tester.pumpAndSettle();
      await tester.tap(simBtn);
      await tester.pumpAndSettle();

      expect(find.text('İhtiyaç Karşılandı — Artık Aramayın'), findsOneWidget);
      expect(find.byKey(const Key('live_share_privacy_hidden')), findsOneWidget);
      expect(find.byKey(const Key('live_share_contact_visible')), findsNothing);
    });

    test('Şehirler Arası Planlı Ameliyat & Takas Kodu üretme ve kotadan düşme', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(surgeryExchangeProvider.notifier);
      final order = notifier.createExchangeOrder(
        patientName: 'Veli Demir',
        protocolNo: 'PRT-2026-9910',
        hospitalName: 'Ankara Bilkent Şehir Hastanesi',
        hospitalCity: 'Ankara',
        department: 'Kalp ve Damar Cerrahisi',
        bloodGroup: 'A+',
        unitsRequired: 3,
        surgeryDate: DateTime(2026, 2, 10),
      );

      expect(order.exchangeCode, startsWith('TKS-ANK-2026-'));
      expect(order.maskedPatientName, isNot(contains('Veli')));
      expect(order.remainingUnits, 3);

      final balance = notifier.redeemExchangeCode(
        exchangeCode: order.exchangeCode,
        sourceCity: 'İzmir',
        sourceCenterName: 'İzmir Konak Kan Merkezi',
        donorName: 'Ayşe Demir',
      );

      expect(balance.sourceCity, 'İzmir');
      expect(balance.targetCity, 'Ankara');
      expect(balance.unitsCredited, 1);

      final updated = notifier.findByCode(order.exchangeCode)!;
      expect(updated.unitsFulfilled, 1);
      expect(updated.remainingUnits, 2);
    });

    test('Umut Nöbeti Trombosit Takvimi gün seçimi ve 2 gün önce hatırlatma planlama',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(plateletVigilProvider.notifier);
      final initialSchedule = container.read(plateletVigilProvider).schedules.first;
      final availableSlot = initialSchedule.slots.firstWhere((s) => s.isAvailable);

      final reminder = notifier.claimVigilDay(
        scheduleId: initialSchedule.id,
        slotId: availableSlot.id,
        donorName: 'Caner Öztürk',
      );

      expect(
        reminder.scheduledAt,
        availableSlot.donationDate.subtract(const Duration(days: 2)),
      );
      expect(reminder.message, contains(availableSlot.dateLabel));
      expect(container.read(plateletVigilProvider).scheduledReminders, isNotEmpty);
    });

    testWidgets('Mini Check-Up Özeti ve 72 Saatlik Toparlanma Koçu etkileşimi',
        (tester) async {
      final summary = MiniCheckupSummary.fromVitals(
        hemoglobinGdL: 14.5,
        systolicMmHg: 120,
        diastolicMmHg: 78,
        pulseBpm: 74,
        serologyCleared: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    MiniCheckupCard(summary: summary),
                    const RecoveryCoachCard(),
                    const PlateletVigilCalendarPanel(actorRole: 'donor'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Kişisel Sağlık Özeti (Mini Check-Up)'), findsOneWidget);
      expect(find.text('14.5 g/dL • Normal Aralıkta'), findsOneWidget);
      expect(find.text('750 / 2500 ml'), findsOneWidget);

      final waterBtn = find.byKey(const Key('recovery_add_water_btn'));
      await tester.ensureVisible(waterBtn);
      await tester.pumpAndSettle();
      await tester.tap(waterBtn);
      await tester.pumpAndSettle();
      expect(find.text('1000 / 2500 ml'), findsOneWidget);

      final ironItem = find.byKey(const Key('recovery_item_iron-1'));
      await tester.ensureVisible(ironItem);
      await tester.pumpAndSettle();
      await tester.tap(ironItem);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('recovery_coach_card')), findsOneWidget);
    });
  });
}
