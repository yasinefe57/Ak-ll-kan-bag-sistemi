import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/core/security/audit_log.dart';
import 'package:akilli_kan_bagisi/features/campaigns/models/ambassador_models.dart';
import 'package:akilli_kan_bagisi/features/campaigns/services/ambassador_service.dart';
import 'package:akilli_kan_bagisi/features/campaigns/widgets/ambassador_panel.dart';
import 'package:akilli_kan_bagisi/features/donor/models/loyalty_reward_models.dart';
import 'package:akilli_kan_bagisi/features/donor/services/loyalty_reward_service.dart';
import 'package:akilli_kan_bagisi/features/donor/widgets/loyalty_rewards_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/crisis_communication_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/models/cross_border_bridge_models.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/crisis_communication_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/services/cross_border_bridge_service.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/crisis_communication_panel.dart';
import 'package:akilli_kan_bagisi/features/ministry/widgets/cross_border_bridge_panel.dart';

void main() {
  group('Faz V2-16: Gönüllü Kan Elçisi, Sadakat, Kriz İletişimi & Sınır Ötesi Köprü', () {
    test(
        'Gönüllü Kan Elçisi: aylık hedef belirleme, özel davet kodu/linki ve kodla bağış etki sayacı',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(ambassadorProvider.notifier);

      // Profil tipini Üniversite Kulübü yap ve aylık hedefi güncelle
      notifier.switchAmbassadorType(AmbassadorType.universiteKulubu);
      expect(notifier.updateMonthlyTarget(2), isFalse); // geçersiz hedef
      expect(notifier.updateMonthlyTarget(100), isTrue);
      expect(container.read(ambassadorProvider).profile.monthlyTargetUnits, 100);

      // Yeni özel davet kodu ve linki üret
      final url = notifier.generateInviteLink(cityCode: 'ANK');
      final code = container.read(ambassadorProvider).profile.inviteCode;
      expect(code, startsWith('ELCI-ANK-UNI-2026-'));
      expect(url, contains(code));

      // Audit Log kaydı düşmeli
      final auditLogs = container.read(auditLogProvider);
      expect(
        auditLogs.any((e) => e.action == AuditAction.ambassadorInviteGenerated),
        isTrue,
      );

      // Yanlış kodla bağış reddedilmeli
      expect(
        notifier.recordDonationWithInviteCode(inviteCode: 'YANLIS-KOD'),
        isFalse,
      );

      // Doğru kodla +2 ünite bağış: +6 hayat kurtarıldı artışı
      final beforeUnits =
          container.read(ambassadorProvider).profile.collectedUnits;
      final beforeLives = container.read(ambassadorProvider).profile.livesSaved;

      expect(
        notifier.recordDonationWithInviteCode(
          inviteCode: code,
          bloodGroup: '0-',
          units: 2,
        ),
        isTrue,
      );

      final afterProfile = container.read(ambassadorProvider).profile;
      expect(afterProfile.collectedUnits, beforeUnits + 2);
      expect(afterProfile.livesSaved, beforeLives + 6);
      expect(afterProfile.recentImpacts.first.anonymousRefCode, startsWith('ANM-2026-'));
    });

    test(
        'Sağlık & Sosyal Teşvik Puanı: bağış puan birikimi, yetersiz puanda engel ve QR kupon üretimi',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(loyaltyRewardProvider.notifier);
      // Başlangıç bakiyesi: 370 puan
      expect(container.read(loyaltyRewardProvider).pointsBalance, 370);

      // 450 puanlık sigorta indirimi yetersiz puanda engellenmeli
      final blocked = notifier.redeemOffer('offer-health-insurance');
      expect(blocked, isNull);
      expect(container.read(loyaltyRewardProvider).lastError, contains('Yetersiz'));

      // Bağış türlerine göre puan birikimi (+100 Tam Kan, +150 Aferez -> 620 puan)
      notifier.awardPointsForDonation(IncentiveDonationType.wholeBlood);
      notifier.awardPointsForDonation(IncentiveDonationType.apheresis);
      expect(container.read(loyaltyRewardProvider).pointsBalance, 620);

      // Artık 450 puanlık kupon talep edilebilmeli
      final coupon = notifier.redeemOffer('offer-health-insurance');
      expect(coupon, isNotNull);
      expect(coupon!.couponCode, startsWith('KPN-2026-'));
      expect(coupon.qrPayload, contains(coupon.couponCode));
      expect(container.read(loyaltyRewardProvider).pointsBalance, 170);

      // Audit Log kontrolü
      expect(
        container
            .read(auditLogProvider)
            .any((e) => e.action == AuditAction.loyaltyCouponRedeemed),
        isTrue,
      );
    });

    test(
        'Kriz İletişimi Merkezi: 3 kanal metin üretimi (SMS<=160), yayın simülasyonu, Audit Log & RBAC',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(crisisCommunicationProvider.notifier);
      notifier.updateSelection(
        province: 'Hatay',
        bloodGroup: '0 Rh-',
        urgency: CrisisUrgencyLevel.disasterAlert,
      );

      final draft = container.read(crisisCommunicationProvider).draft;
      expect(draft.smsText.length, lessThanOrEqualTo(160));
      expect(draft.smsText, contains('Hatay'));
      expect(draft.socialMediaText, contains('#KanVerHayatKurtar'));
      expect(draft.pressReleaseText, contains('T.C. SAĞLIK BAKANLIĞI'));

      // Yetkisiz rol (donor) yayın simülasyonu başlatamamalı
      final denied = notifier.simulateBroadcast(
        actorRole: 'donor',
        actorName: 'Ali Demir',
      );
      expect(denied, isNull);

      // Ministry rolü yayın simülasyonu başlatabilmeli ve Audit Log'a yazmalı
      final rec = notifier.simulateBroadcast(
        actorRole: 'ministry',
        actorName: 'Ulusal Komuta Merkezi',
      );
      expect(rec, isNotNull);
      expect(rec!.estimatedReach, greaterThan(0));
      expect(
        container
            .read(auditLogProvider)
            .any((e) => e.action == AuditAction.crisisBroadcastSimulated),
        isTrue,
      );
    });

    test(
        'Sınır Ötesi Afet ve Kan Köprüsü: talep/teklif, gümrük hızlı geçiş, soğuk zincir & RBAC',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(crossBorderBridgeProvider.notifier);

      // Yetkisiz rol (donor) engellenmeli
      final denied = notifier.createBridgeTransfer(
        actorRole: 'donor',
        actorName: 'Vatandaş',
        network: PartnerNetwork.europeanUnion,
        partnerCountry: 'Almanya',
        direction: BridgeExchangeDirection.incomingRequest,
        productType: 'Plazma',
        bloodGroup: '0 Rh-',
        units: 30,
      );
      expect(denied, isNull);

      // Ministry rolü ile plazma talebi oluştur (-25.0°C soğuk zincir)
      final created = notifier.createBridgeTransfer(
        actorRole: 'ministry',
        actorName: 'Ulusal Komuta Merkezi',
        network: PartnerNetwork.europeanUnion,
        partnerCountry: 'Almanya',
        direction: BridgeExchangeDirection.incomingRequest,
        productType: 'Plazma',
        bloodGroup: '0 Rh-',
        units: 30,
      );
      expect(created, isNotNull);
      expect(created!.anonymousUnitCode, startsWith('ISBT-EU-SERO-'));
      expect(created.coldChainTempC, -25.0);
      expect(created.isColdChainSafe, isTrue);
      expect(created.customsStatus, CustomsClearanceStatus.preparing);

      // Gümrük hızlı geçiş evrakını ilerlet: Hazırlanıyor -> Onaylandı -> Sınır Geçişi Tamamlandı
      expect(
        notifier.advanceCustomsStatus(
          actorRole: 'ministry',
          actorName: 'Ulusal Komuta Merkezi',
          transferId: created.id,
        ),
        isTrue,
      );
      var updated = container
          .read(crossBorderBridgeProvider)
          .transfers
          .firstWhere((t) => t.id == created.id);
      expect(updated.customsStatus, CustomsClearanceStatus.approvedCorridor);

      expect(
        notifier.advanceCustomsStatus(
          actorRole: 'ministry',
          actorName: 'Ulusal Komuta Merkezi',
          transferId: created.id,
        ),
        isTrue,
      );
      updated = container
          .read(crossBorderBridgeProvider)
          .transfers
          .firstWhere((t) => t.id == created.id);
      expect(updated.customsStatus, CustomsClearanceStatus.borderCleared);

      // Audit Log kontrolü
      final logs = container.read(auditLogProvider);
      expect(
        logs.any((e) => e.action == AuditAction.crossBorderBridgeCreated),
        isTrue,
      );
      expect(
        logs.any((e) => e.action == AuditAction.crossBorderCustomsAdvanced),
        isTrue,
      );
    });

    testWidgets(
        'RBAC İzolasyonu: Kriz İletişimi ve Sınır Ötesi Köprü donor rolünde kilitlenir',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    CrisisCommunicationPanel(
                      actorRole: 'donor',
                      actorName: 'Test Donör',
                    ),
                    CrossBorderBridgePanel(
                      actorRole: 'donor',
                      actorName: 'Test Donör',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('crisis_comms_rbac_denied')), findsOneWidget);
      expect(find.byKey(const Key('cross_border_rbac_denied')), findsOneWidget);
    });

    testWidgets(
        'Widget Etkileşim & Mobil Responsive (360x640): Elçi, Sadakat, Kriz İletişimi ve Sınır Ötesi Köprü taşmasız çalışır',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(12),
                child: Column(
                  children: [
                    AmbassadorPanel(actorRole: 'donor'),
                    SizedBox(height: 16),
                    LoyaltyRewardsPanel(actorRole: 'donor'),
                    SizedBox(height: 16),
                    CrisisCommunicationPanel(
                      actorRole: 'ministry',
                      actorName: 'Ulusal Komuta Merkezi',
                    ),
                    SizedBox(height: 16),
                    CrossBorderBridgePanel(
                      actorRole: 'ministry',
                      actorName: 'Ulusal Komuta Merkezi',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('ambassador_panel_root')), findsOneWidget);
      expect(find.byKey(const Key('loyalty_rewards_panel_root')), findsOneWidget);
      expect(find.byKey(const Key('crisis_comms_panel_root')), findsOneWidget);
      expect(
        find.byKey(const Key('cross_border_bridge_panel_root')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
