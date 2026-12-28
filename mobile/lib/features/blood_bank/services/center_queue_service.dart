import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/tr_provinces.dart';
import '../models/center_queue_models.dart';

class CenterQueueState {
  const CenterQueueState({
    required this.centers,
    this.selectedProvince = 'Ankara',
    this.activeTicket,
    this.lastNotification,
  });

  final List<BloodCenterQueueStatus> centers;
  final String selectedProvince;
  final OnlineQueueTicket? activeTicket;
  final String? lastNotification;

  CenterQueueState copyWith({
    List<BloodCenterQueueStatus>? centers,
    String? selectedProvince,
    OnlineQueueTicket? activeTicket,
    bool clearTicket = false,
    String? lastNotification,
    bool clearNotification = false,
  }) {
    return CenterQueueState(
      centers: centers ?? this.centers,
      selectedProvince: selectedProvince ?? this.selectedProvince,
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
            centers: centersForProvince('Ankara'),
            selectedProvince: 'Ankara',
          ),
        );

  int _seq = 41;

  /// Seçili il için en az 1 (büyükşehirlerde 2-3) deterministik kan merkezi üretir.
  /// 81 ilin tamamı desteklenir; hiçbir ilde boş liste dönmez.
  static List<BloodCenterQueueStatus> centersForProvince(String provinceName) {
    if (provinceName == 'Ankara') {
      return _initialAnkaraCenters();
    }
    final meta = getProvinceMeta(provinceName);
    final plate = meta.plateCode.toString().padLeft(2, '0');
    final slug = normalizeTurkishSearch(provinceName).replaceAll(' ', '_');
    final people1 = 2 + (meta.plateCode % 6);
    final people2 = 4 + ((meta.plateCode * 3) % 8);
    final wait1 = people1 * 3;
    final wait2 = people2 * 3;

    return [
      BloodCenterQueueStatus(
        centerId: 'km_${slug}_kizilay',
        centerName: 'Kızılay $provinceName Kan Bağışı Merkezi',
        district: 'Merkez / $provinceName',
        distanceKm: double.parse((1.4 + (meta.plateCode % 4) * 0.7).toStringAsFixed(1)),
        isOpen: true,
        crowdLevel: _crowdForPeople(people1),
        peopleAhead: people1,
        estimatedWaitMinutes: wait1,
        address: 'Cumhuriyet Meydanı No: ${10 + meta.plateCode}, Merkez / $provinceName',
        phone: '${meta.phoneAreaCode} 212 $plate 68',
      ),
      BloodCenterQueueStatus(
        centerId: 'km_${slug}_hastane',
        centerName: '$provinceName Şehir / Devlet Hastanesi Kan Merkezi',
        district: '${meta.region} / $provinceName',
        distanceKm: double.parse((4.2 + (meta.plateCode % 5) * 0.9).toStringAsFixed(1)),
        isOpen: true,
        crowdLevel: _crowdForPeople(people2),
        peopleAhead: people2,
        estimatedWaitMinutes: wait2,
        address: 'Hastane Bulvarı Sağlık Kampüsü No: ${meta.plateCode}, $provinceName',
        phone: '${meta.phoneAreaCode} 224 $plate 00',
      ),
    ];
  }

  /// Seçili ili günceller ve o ile ait kan merkezlerini yükler.
  void selectProvince(String provinceName) {
    final target = TR_PROVINCES.contains(provinceName) ? provinceName : 'Ankara';
    if (target == state.selectedProvince && state.centers.isNotEmpty) return;
    state = state.copyWith(
      selectedProvince: target,
      centers: centersForProvince(target),
      clearNotification: true,
    );
  }

  static List<BloodCenterQueueStatus> _initialAnkaraCenters() => const [
        BloodCenterQueueStatus(
          centerId: 'km_ank_kizilay',
          centerName: 'Kızılay Çankaya Kan Alma Merkezi',
          district: 'Çankaya / Ankara',
          distanceKm: 1.8,
          isOpen: true,
          crowdLevel: CenterCrowdLevel.low,
          peopleAhead: 2,
          estimatedWaitMinutes: 6,
          address: 'Atatürk Bulvarı No: 124, Kızılay, Çankaya / Ankara',
          phone: '0312 430 18 68',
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
          address: 'Üniversiteler Mah. 1604. Cad. No: 9, Bilkent / Ankara',
          phone: '0312 552 60 00',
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
          address: 'Varlık Mah. Halil Sezai Erkut Cad. No: 5, Yenimahalle / Ankara',
          phone: '0312 797 00 00',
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
