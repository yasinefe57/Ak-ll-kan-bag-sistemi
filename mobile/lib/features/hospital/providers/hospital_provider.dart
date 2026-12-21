import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/hospital_models.dart';

class HospitalPortalState {
  const HospitalPortalState({
    required this.hospitalName,
    required this.orders,
    required this.stocks,
  });

  final String hospitalName;
  final List<HospitalBloodOrder> orders;
  final List<HospitalStockItem> stocks;

  int get pendingCrossMatchCount => orders
      .where((o) => o.crossMatchStatus == CrossMatchStatus.pending)
      .length;

  int get readyCount => orders
      .where((o) => o.crossMatchStatus == CrossMatchStatus.readyForTransfusion)
      .length;

  int get criticalStockCount => stocks.where((s) => s.isCritical).length;

  HospitalPortalState copyWith({
    List<HospitalBloodOrder>? orders,
    List<HospitalStockItem>? stocks,
  }) {
    return HospitalPortalState(
      hospitalName: hospitalName,
      orders: orders ?? this.orders,
      stocks: stocks ?? this.stocks,
    );
  }
}

class HospitalPortalNotifier extends StateNotifier<HospitalPortalState> {
  HospitalPortalNotifier() : super(_buildInitial());

  static HospitalPortalState _buildInitial() {
    final now = DateTime.now();
    return HospitalPortalState(
      hospitalName: 'İstanbul Şehir Hastanesi Transfüzyon Merkezi',
      orders: [
        HospitalBloodOrder(
          id: 'ord-101',
          protocolNo: 'PRT-2026-8412',
          patientMaskedName: 'M*** K***',
          department: 'Acil Servis (Kırmızı Alan)',
          bloodGroup: '0-',
          units: 2,
          isCritical: true,
          crossMatchStatus: CrossMatchStatus.pending,
          createdAt: now.subtract(const Duration(minutes: 14)),
          unitBarcode: 'ISBT-900412',
        ),
        HospitalBloodOrder(
          id: 'ord-102',
          protocolNo: 'PRT-2026-8395',
          patientMaskedName: 'E*** D***',
          department: 'Kalp ve Damar Cerrahisi',
          bloodGroup: 'A+',
          units: 3,
          isCritical: true,
          crossMatchStatus: CrossMatchStatus.compatible,
          createdAt: now.subtract(const Duration(minutes: 42)),
          unitBarcode: 'ISBT-900389',
        ),
        HospitalBloodOrder(
          id: 'ord-103',
          protocolNo: 'PRT-2026-8340',
          patientMaskedName: 'S*** T***',
          department: 'Hematoloji Servisi',
          bloodGroup: 'B-',
          units: 1,
          isCritical: false,
          crossMatchStatus: CrossMatchStatus.readyForTransfusion,
          createdAt: now.subtract(const Duration(hours: 2)),
          unitBarcode: 'ISBT-900311',
        ),
      ],
      stocks: const [
        HospitalStockItem(
            bloodGroup: '0-',
            availableUnits: 4,
            reservedUnits: 2,
            criticalThreshold: 6),
        HospitalStockItem(
            bloodGroup: '0+',
            availableUnits: 19,
            reservedUnits: 4,
            criticalThreshold: 10),
        HospitalStockItem(
            bloodGroup: 'A-',
            availableUnits: 5,
            reservedUnits: 2,
            criticalThreshold: 6),
        HospitalStockItem(
            bloodGroup: 'A+',
            availableUnits: 24,
            reservedUnits: 5,
            criticalThreshold: 12),
        HospitalStockItem(
            bloodGroup: 'B-',
            availableUnits: 3,
            reservedUnits: 1,
            criticalThreshold: 5),
        HospitalStockItem(
            bloodGroup: 'B+',
            availableUnits: 14,
            reservedUnits: 2,
            criticalThreshold: 8),
        HospitalStockItem(
            bloodGroup: 'AB-',
            availableUnits: 2,
            reservedUnits: 1,
            criticalThreshold: 4),
        HospitalStockItem(
            bloodGroup: 'AB+',
            availableUnits: 11,
            reservedUnits: 1,
            criticalThreshold: 5),
      ],
    );
  }

  /// Hasta protokol/barkod doğrulamalı yeni kan istemi oluşturur (KVKK maskeli).
  HospitalBloodOrder createVerifiedOrder({
    required String protocolNo,
    required String patientFullName,
    required String department,
    required String bloodGroup,
    required int units,
    required bool isCritical,
  }) {
    final now = DateTime.now();
    final barcodeSuffix = (now.millisecondsSinceEpoch % 900000) + 100000;
    final order = HospitalBloodOrder(
      id: 'ord-${now.millisecondsSinceEpoch}',
      protocolNo: protocolNo.trim().toUpperCase(),
      patientMaskedName: maskPatientName(patientFullName),
      department: department,
      bloodGroup: bloodGroup,
      units: units,
      isCritical: isCritical,
      crossMatchStatus: CrossMatchStatus.pending,
      createdAt: now,
      unitBarcode: 'ISBT-$barcodeSuffix',
    );
    state = state.copyWith(orders: [order, ...state.orders]);
    return order;
  }

  /// Çapraz eşleştirme (Cross-Match) durumunu günceller.
  void updateCrossMatchStatus(String orderId, CrossMatchStatus newStatus) {
    final target = state.orders.where((o) => o.id == orderId).firstOrNull;
    if (target == null) return;

    final updatedOrders = [
      for (final o in state.orders)
        if (o.id == orderId) o.copyWith(crossMatchStatus: newStatus) else o,
    ];

    var updatedStocks = state.stocks;
    if (newStatus == CrossMatchStatus.readyForTransfusion &&
        target.crossMatchStatus != CrossMatchStatus.readyForTransfusion) {
      updatedStocks = [
        for (final s in state.stocks)
          if (s.bloodGroup == target.bloodGroup)
            s.copyWith(
              availableUnits: (s.availableUnits - target.units).clamp(0, 999),
              reservedUnits: s.reservedUnits + target.units,
            )
          else
            s,
      ];
    }

    state = state.copyWith(orders: updatedOrders, stocks: updatedStocks);
  }

  /// Hastane içi stok miktarını günceller (+/- ünite).
  void adjustStock(String bloodGroup, int delta) {
    state = state.copyWith(
      stocks: [
        for (final s in state.stocks)
          if (s.bloodGroup == bloodGroup)
            s.copyWith(
              availableUnits: (s.availableUnits + delta).clamp(0, 999),
            )
          else
            s,
      ],
    );
  }
}

final hospitalPortalProvider =
    StateNotifierProvider<HospitalPortalNotifier, HospitalPortalState>((ref) {
  return HospitalPortalNotifier();
});
