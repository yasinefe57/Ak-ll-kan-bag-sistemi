import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/center_queue_models.dart';

class CenterQueueState {
  const CenterQueueState({
    required this.centers,
    this.activeTicket,
    this.lastNotification,
  });

  final List<BloodCenterQueueStatus> centers;
  final OnlineQueueTicket? activeTicket;
  final String? lastNotification;

  CenterQueueState copyWith({
    List<BloodCenterQueueStatus>? centers,
    OnlineQueueTicket? activeTicket,
    bool clearTicket = false,
    String? lastNotification,
    bool clearNotification = false,
  }) {
    return CenterQueueState(
      centers: centers ?? this.centers,
      activeTicket: clearTicket ? null : (activeTicket ?? this.activeTicket),
      lastNotification: clearNotification
          ? null
          : (lastNotification ?? this.lastNotification),
    );
  }
}

class CenterQueueNotifier extends StateNotifier<CenterQueueState> {
  CenterQueueNotifier()
      : super(
          CenterQueueState(
            centers: _initialCenters(),
          ),
        );

  int _seq = 41;

  static List<BloodCenterQueueStatus> _initialCenters() => const [
        BloodCenterQueueStatus(
          centerId: 'km_ank_kizilay',
          centerName: 'Kızılay Çankaya Kan Alma Merkezi',
          district: 'Çankaya / Ankara',
          distanceKm: 1.8,
          isOpen: true,
          crowdLevel: CenterCrowdLevel.low,
          peopleAhead: 2,
          estimatedWaitMinutes: 6,
        ),
        BloodCenterQueueStatus(
          centerId: 'km_ank_bilkent',
          centerName: 'Ankara Bilkent Şehir Hastanesi Kan Merkezi',
          district: 'Bilkent / Ankara',
          distanceKm: 6.4,
          isOpen: true,
          crowdLevel: CenterCrowdLevel.medium,
          peopleAhead: 5,
          estimatedWaitMinutes: 14,
        ),
        BloodCenterQueueStatus(
          centerId: 'km_ank_etlik',
          centerName: 'Etlik Şehir Hastanesi Aferez & Kan Birimi',
          district: 'Yenimahalle / Ankara',
          distanceKm: 8.9,
          isOpen: true,
          crowdLevel: CenterCrowdLevel.high,
          peopleAhead: 11,
          estimatedWaitMinutes: 28,
        ),
      ];

  OnlineQueueTicket? takeQueueTicket(String centerId) {
    final idx = state.centers.indexWhere((c) => c.centerId == centerId);
    if (idx < 0) return null;
    final center = state.centers[idx];
    if (!center.isOpen) return null;

    _seq += 1;
    final code = 'SIRA-ANK-${_seq.toString().padLeft(3, '0')}';
    final ahead = center.peopleAhead;
    final wait = center.estimatedWaitMinutes;
    final near = ahead <= 2;

    final ticket = OnlineQueueTicket(
      ticketId: 'qt_${DateTime.now().millisecondsSinceEpoch}',
      queueNumber: code,
      centerId: center.centerId,
      centerName: center.centerName,
      issuedAt: DateTime.now(),
      peopleAhead: ahead,
      estimatedMinutes: wait,
      nearTurnNotified: near,
    );

    final updatedCenters = [...state.centers];
    updatedCenters[idx] = center.copyWith(
      peopleAhead: ahead + 1,
      estimatedWaitMinutes: wait + 3,
      crowdLevel: _crowdForPeople(ahead + 1),
    );

    state = state.copyWith(
      centers: updatedCenters,
      activeTicket: ticket,
      lastNotification: near
          ? '$code sıranız yaklaştı (~$wait dk). Lütfen merkeze doğru hareket edin.'
          : '$code numaralı online sıranız oluşturuldu (~$wait dk bekleme).',
    );
    return ticket;
  }

  /// Sıra ilerlemesini simüle eder ve <= 2 kişi kaldığında bildirim tetikler.
  void advanceQueueSimulation() {
    final current = state.activeTicket;
    if (current == null) return;

    final nextAhead = (current.peopleAhead - 2).clamp(0, 999);
    final nextMinutes = (nextAhead * 3).clamp(0, 120);
    final near = nextAhead <= 2;

    final updatedTicket = current.copyWith(
      peopleAhead: nextAhead,
      estimatedMinutes: nextMinutes,
      nearTurnNotified: current.nearTurnNotified || near,
    );

    final notif = nextAhead == 0
        ? '${current.queueNumber} sıranız geldi! Kan alma bankosuna geçebilirsiniz.'
        : near
            ? '${current.queueNumber} sıranıza $nextAhead kişi kaldı (~$nextMinutes dk). Hazırlanın!'
            : '${current.queueNumber} güncellendi: Önünüzde $nextAhead kişi (~$nextMinutes dk).';

    state = state.copyWith(
      activeTicket: updatedTicket,
      lastNotification: notif,
    );
  }

  void cancelTicket() {
    if (state.activeTicket == null) return;
    state = state.copyWith(
      clearTicket: true,
      lastNotification: 'Online sıra numaranız iptal edildi.',
    );
  }

  static CenterCrowdLevel _crowdForPeople(int people) {
    if (people <= 3) return CenterCrowdLevel.low;
    if (people <= 7) return CenterCrowdLevel.medium;
    return CenterCrowdLevel.high;
  }
}

final centerQueueProvider =
    StateNotifierProvider<CenterQueueNotifier, CenterQueueState>((ref) {
  return CenterQueueNotifier();
});
