import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AsosAfadIncidentType {
  majorTrafficAccident('112 ASOS • Büyük Trafik Kazası'),
  naturalDisaster('AFAD • Bölgesel Afet Vakası');

  const AsosAfadIncidentType(this.label);
  final String label;
}

enum AsosPreAlertStatus {
  pendingHospital('Hastane Ön Hazırlık Bekliyor'),
  stockReserved('O Rh- Stok Ayrıldı ve Onaylandı');

  const AsosPreAlertStatus(this.label);
  final String label;
}

/// 112 ASOS / AFAD üzerinden gelen otomatik ön hazırlık acil kan istemi.
class AsosPreAlertOrder {
  const AsosPreAlertOrder({
    required this.id,
    required this.incidentCode,
    required this.incidentType,
    required this.locationSummary,
    required this.targetTraumaCenter,
    required this.bloodGroup,
    required this.unitsRequested,
    required this.ambulanceEtaMinutes,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String incidentCode;
  final AsosAfadIncidentType incidentType;
  final String locationSummary;
  final String targetTraumaCenter;
  final String bloodGroup;
  final int unitsRequested;
  final int ambulanceEtaMinutes;
  final AsosPreAlertStatus status;
  final DateTime createdAt;

  AsosPreAlertOrder copyWith({AsosPreAlertStatus? status}) {
    return AsosPreAlertOrder(
      id: id,
      incidentCode: incidentCode,
      incidentType: incidentType,
      locationSummary: locationSummary,
      targetTraumaCenter: targetTraumaCenter,
      bloodGroup: bloodGroup,
      unitsRequested: unitsRequested,
      ambulanceEtaMinutes: ambulanceEtaMinutes,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}

class AsosAfadBridgeState {
  const AsosAfadBridgeState({
    this.orders = const [],
    this.lastDispatchBanner,
  });

  final List<AsosPreAlertOrder> orders;
  final String? lastDispatchBanner;

  int get pendingCount => orders
      .where((o) => o.status == AsosPreAlertStatus.pendingHospital)
      .length;

  AsosAfadBridgeState copyWith({
    List<AsosPreAlertOrder>? orders,
    String? lastDispatchBanner,
  }) {
    return AsosAfadBridgeState(
      orders: orders ?? this.orders,
      lastDispatchBanner: lastDispatchBanner ?? this.lastDispatchBanner,
    );
  }
}

class AsosAfadBridgeNotifier extends StateNotifier<AsosAfadBridgeState> {
  AsosAfadBridgeNotifier() : super(const AsosAfadBridgeState());

  /// 112 ASOS veya AFAD simülasyon vakası tetikler ve en yakın travma
  /// merkezine otomatik O Rh- ön hazırlık kan istemi düşürür.
  AsosPreAlertOrder triggerIncident({
    required AsosAfadIncidentType type,
    String? customLocation,
    String? customTraumaCenter,
  }) {
    final now = DateTime.now();
    final isAccident = type == AsosAfadIncidentType.majorTrafficAccident;
    final order = AsosPreAlertOrder(
      id: 'asos-${now.microsecondsSinceEpoch}',
      incidentCode: isAccident
          ? 'ASOS-112-${now.millisecondsSinceEpoch % 10000}'
          : 'AFAD-KRZ-${now.millisecondsSinceEpoch % 10000}',
      incidentType: type,
      locationSummary: customLocation ??
          (isAccident
              ? 'TEM Otoyolu Bolu Dağı Geçişi (Çoklu Araç)'
              : 'Marmara Güney Hattı — Saha Koordinasyon Bölgesi'),
      targetTraumaCenter: customTraumaCenter ??
          (isAccident
              ? 'Ankara Bilkent Şehir Hastanesi Travma Merkezi'
              : 'İstanbul Başakşehir Çam ve Sakura Şehir Hastanesi'),
      bloodGroup: '0-',
      unitsRequested: isAccident ? 6 : 12,
      ambulanceEtaMinutes: isAccident ? 11 : 18,
      status: AsosPreAlertStatus.pendingHospital,
      createdAt: now,
    );

    state = state.copyWith(
      orders: [order, ...state.orders],
      lastDispatchBanner:
          '${order.incidentCode}: ${order.targetTraumaCenter} için ${order.unitsRequested} Ünite ${order.bloodGroup} ön hazırlık istemi iletildi (ETA ${order.ambulanceEtaMinutes} dk).',
    );
    return order;
  }

  /// Hastane/Hekim panelinden gelen 112/AFAD istemini onaylayıp O Rh- stok ayırır.
  void reserveStockForOrder(String orderId) {
    state = state.copyWith(
      orders: [
        for (final o in state.orders)
          if (o.id == orderId)
            o.copyWith(status: AsosPreAlertStatus.stockReserved)
          else
            o,
      ],
    );
  }
}

final asosAfadBridgeProvider =
    StateNotifierProvider<AsosAfadBridgeNotifier, AsosAfadBridgeState>(
  (ref) => AsosAfadBridgeNotifier(),
);
