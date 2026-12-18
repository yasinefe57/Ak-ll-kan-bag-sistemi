import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akilli_kan_bagisi/features/donor/models/donor_models.dart';
import 'package:akilli_kan_bagisi/features/notifications/models/notification_models.dart';
import 'package:akilli_kan_bagisi/features/notifications/providers/notification_provider.dart';
import 'package:akilli_kan_bagisi/features/notifications/repositories/notification_repository.dart';
import 'package:akilli_kan_bagisi/features/notifications/services/push_notification_service.dart';

void main() {
  group('Faz 8 — Bağışçı Bekleme Süresi (90/120 Gün) ve Rozet Sistemi', () {
    test('Erkek bağışçı için 90 gün bekleme geri sayımı doğru hesaplanır', () {
      final now = DateTime(2026, 12, 19);
      final profile = DonorProfileSummary(
        donorName: 'Test Bağışçı',
        bloodGroup: '0-',
        gender: DonorGender.male,
        totalDonations: 1,
        emergencyDonations: 0,
        lastDonationDate: now.subtract(const Duration(days: 60)),
      );

      expect(profile.remainingCooldownDays(now: now), 30);
      expect(profile.isEligible(now: now), isFalse);
    });

    test('Kadın bağışçı için 120 gün bekleme süresi dolduğunda uygun döner', () {
      final now = DateTime(2026, 12, 19);
      final profile = DonorProfileSummary(
        donorName: 'Test Kadın Bağışçı',
        bloodGroup: 'A+',
        gender: DonorGender.female,
        totalDonations: 3,
        emergencyDonations: 1,
        lastDonationDate: now.subtract(const Duration(days: 125)),
      );

      expect(profile.remainingCooldownDays(now: now), 0);
      expect(profile.isEligible(now: now), isTrue);

      final badges = profile.evaluateBadges();
      final earnedIds = badges.where((b) => b.earned).map((b) => b.id).toSet();
      expect(earnedIds, contains('badge-first-drop'));
      expect(earnedIds, contains('badge-regular-donor'));
      expect(earnedIds, contains('badge-emergency-hero'));
      expect(earnedIds, isNot(contains('badge-life-saver')));
    });
  });

  group('Faz 8 — Bildirim Merkezi Tek Dokunuşla Kabul/Ret ve KVKK', () {
    test('İletişim bilgisi yalnızca kabul edilince paylaşılır, reddedilince gizli kalır',
        () async {
      EmergencyCallNotification? acceptedCallbackItem;
      final repo = NotificationRepository(
        dio: Dio(BaseOptions(baseUrl: 'http://127.0.0.1:1')),
      );
      final notifier = NotificationCenterNotifier(
        repository: repo,
        pushService: PushNotificationService(),
        onEmergencyAccepted: (call) => acceptedCallbackItem = call,
      );

      await notifier.loadNotifications();
      expect(notifier.state.items.isNotEmpty, isTrue);

      final first = notifier.state.items.first;
      expect(first.contactShared, isFalse);

      // Tek dokunuşla kabul et
      await notifier.respondToNotification(
        notificationId: first.id,
        accept: true,
      );

      final updatedFirst =
          notifier.state.items.firstWhere((n) => n.id == first.id);
      expect(updatedFirst.responseStatus, NotificationResponseStatus.accepted);
      expect(updatedFirst.contactShared, isTrue);
      expect(acceptedCallbackItem?.id, first.id);

      // İkinci bildirimi tek dokunuşla reddet
      final second = notifier.state.items[1];
      await notifier.respondToNotification(
        notificationId: second.id,
        accept: false,
      );

      final updatedSecond =
          notifier.state.items.firstWhere((n) => n.id == second.id);
      expect(updatedSecond.responseStatus, NotificationResponseStatus.declined);
      expect(updatedSecond.contactShared, isFalse);
    });
  });
}
