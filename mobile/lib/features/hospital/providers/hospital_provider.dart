import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../hemovigilance/services/isbt128_service.dart';
import '../models/fefo_models.dart';
import '../models/hospital_models.dart';
import '../services/fefo_transfer_engine.dart';

class HospitalPortalState {
  const HospitalPortalState({
    required this.hospitalName,
    required this.orders,
    required this.stocks,
    required this.fefoInventory,
    required this.nearbyHospitals,
    this.stockMovements = const [],
  });

  final String hospitalName;
  final List<HospitalBloodOrder> orders;
  final List<HospitalStockItem> stocks;
  final List<HospitalFefoUnit> fefoInventory;
  final List<NearbyHospitalDemand> nearbyHospitals;
  final List<HospitalStockMovementLog> stockMovements;

  int get pendingCrossMatchCount => orders
      .where((o) => o.crossMatchStatus == CrossMatchStatus.pending)
      .length;

  int get readyCount => orders
      .where((o) => o.crossMatchStatus == CrossMatchStatus.readyForTransfusion)
      .length;

  int get criticalStockCount => stocks.where((s) => s.isCritical).length;

  List<HospitalFefoUnit> get sortedFefoInventory =>
      FefoTransferEngine.sortFefo(fefoInventory);

  int get fireRiskCount =>
      fefoInventory.where((u) => u.isFireRiskAt(DateTime.now())).length;

  List<FefoTransferSuggestion> get transferSuggestions =>
      FefoTransferEngine.suggestTransfers(
        inventory: fefoInventory,
        nearbyHospitals: nearbyHospitals,
      );

  HospitalPortalState copyWith({
    List<HospitalBloodOrder>? orders,
    List<HospitalStockItem>? stocks,
    List<HospitalFefoUnit>? fefoInventory,
    List<NearbyHospitalDemand>? nearbyHospitals,
    List<HospitalStockMovementLog>? stockMovements,
  }) {
    return HospitalPortalState(
      hospitalName: hospitalName,
      orders: orders ?? this.orders,
      stocks: stocks ?? this.stocks,
      fefoInventory: fefoInventory ?? this.fefoInventory,
      nearbyHospitals: nearbyHospitals ?? this.nearbyHospitals,
      stockMovements: stockMovements ?? this.stockMovements,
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
          pastReactions: const ['Hafif Alerjik Ürtiker (2023)'],
        ),
        HospitalBloodOrder(
          id: 'ord-104',
          protocolNo: 'PRT-2026-8299',
          patientMaskedName: 'H*** A***',
          department: 'Hematoloji Servisi',
          bloodGroup: 'A-',
          units: 2,
          isCritical: true,
          crossMatchStatus: CrossMatchStatus.pending,
          createdAt: now.subtract(const Duration(hours: 3)),
          unitBarcode: 'ISBT-900277',
          pastReactions: const ['Febril Non-Hemolitik (2024)'],
          detectedAntibodies: const ['Anti-Kell', 'Anti-E'],
          unitAntigenTags: const ['Kell+'],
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
      fefoInventory: [
        HospitalFefoUnit(
          id: 'fefo-1',
          isbtUnit: Isbt128Service.generate(
            centerCode: '3401',
            collectedAt: now.subtract(const Duration(days: 4)),
            sequence: 10412,
            bloodGroup: '0-',
            productCode: BloodComponentShelfType.trombosit.isbtProductCode,
            shelfLifeDays: BloodComponentShelfType.trombosit.shelfLifeDays,
          ),
          componentType: BloodComponentShelfType.trombosit,
          bloodGroup: '0-',
          expiresAt: now.add(const Duration(days: 1)),
        ),
        HospitalFefoUnit(
          id: 'fefo-2',
          isbtUnit: Isbt128Service.generate(
            centerCode: '3401',
            collectedAt: now.subtract(const Duration(days: 38)),
            sequence: 9814,
            bloodGroup: 'A+',
            productCode: BloodComponentShelfType.eritrosit.isbtProductCode,
            shelfLifeDays: BloodComponentShelfType.eritrosit.shelfLifeDays,
          ),
          componentType: BloodComponentShelfType.eritrosit,
          bloodGroup: 'A+',
          expiresAt: now.add(const Duration(days: 4)),
        ),
        HospitalFefoUnit(
          id: 'fefo-3',
          isbtUnit: Isbt128Service.generate(
            centerCode: '3401',
            collectedAt: now.subtract(const Duration(days: 16)),
            sequence: 10190,
            bloodGroup: 'B-',
            productCode: BloodComponentShelfType.eritrosit.isbtProductCode,
            shelfLifeDays: BloodComponentShelfType.eritrosit.shelfLifeDays,
          ),
          componentType: BloodComponentShelfType.eritrosit,
          bloodGroup: 'B-',
          expiresAt: now.add(const Duration(days: 26)),
        ),
        HospitalFefoUnit(
          id: 'fefo-4',
          isbtUnit: Isbt128Service.generate(
            centerCode: '3401',
            collectedAt: now.subtract(const Duration(days: 120)),
            sequence: 7210,
            bloodGroup: '0+',
            productCode: BloodComponentShelfType.tdp.isbtProductCode,
            shelfLifeDays: BloodComponentShelfType.tdp.shelfLifeDays,
          ),
          componentType: BloodComponentShelfType.tdp,
          bloodGroup: '0+',
          expiresAt: now.add(const Duration(days: 245)),
        ),
      ],
      nearbyHospitals: const [
        NearbyHospitalDemand(
          hospitalId: 'hosp-2',
          hospitalName: 'Kartal Dr. Lütfi Kırdar Şehir Hastanesi',
          district: 'Kartal / İstanbul',
          distanceKm: 6.4,
          urgentBloodGroups: ['0-', 'A+'],
          neededUnits: 5,
        ),
        NearbyHospitalDemand(
          hospitalId: 'hosp-3',
          hospitalName: 'Marmara Ünv. Pendik EAH',
          district: 'Pendik / İstanbul',
          distanceKm: 11.2,
          urgentBloodGroups: ['A+', 'B-'],
          neededUnits: 4,
        ),
      ],
      stockMovements: [
        HospitalStockMovementLog(
          id: 'mov-init-1',
          timestamp: now.subtract(const Duration(minutes: 38)),
          doctorName: 'Uzm. Dr. Ayşe Karahan',
          bloodGroup: '0-',
          type: StockMovementType.inbound,
          units: 2,
          dinBarcode: Isbt128Service.generate(
            centerCode: '3401',
            collectedAt: now.subtract(const Duration(days: 2)),
            sequence: 10841,
            bloodGroup: '0-',
          ).dinWithCheck,
          expiryDate: now.add(const Duration(days: 40)),
          inboundSource: StockInboundSource.kizilayShipment,
          justification: 'Kızılay Sevkiyatı • SKT: '
              '${now.add(const Duration(days: 40)).day.toString().padLeft(2, '0')}.'
              '${now.add(const Duration(days: 40)).month.toString().padLeft(2, '0')}.'
              '${now.add(const Duration(days: 40)).year}',
        ),
        HospitalStockMovementLog(
          id: 'mov-init-2',
          timestamp: now.subtract(const Duration(hours: 2, minutes: 15)),
          doctorName: 'Op. Dr. Mehmet Yılmaz',
          bloodGroup: 'A+',
          type: StockMovementType.outbound,
          units: 1,
          dinBarcode: Isbt128Service.generate(
            centerCode: '3401',
            collectedAt: now.subtract(const Duration(days: 12)),
            sequence: 10519,
            bloodGroup: 'A+',
          ).dinWithCheck,
          outboundReason: StockOutboundReason.patientTransfusion,
          patientProtocolNo: 'PRT-2026-8395',
          justification: 'Hasta Transfüzyonu • Protokol No: PRT-2026-8395',
        ),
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
  /// Antikor uyumsuzluğu varsa `Transfüzyona Hazır` onayını güvenlik kilidiyle engeller.
  bool updateCrossMatchStatus(String orderId, CrossMatchStatus newStatus) {
    final target = state.orders.where((o) => o.id == orderId).firstOrNull;
    if (target == null) return false;
    if (newStatus == CrossMatchStatus.readyForTransfusion &&
        !target.canMarkReadyForTransfusion) {
      return false;
    }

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
    return true;
  }

  /// Kontrollü kan bankası stok hareketi (Kabul veya Düşüm) kaydeder.
  /// Doğrudan rastgele sayı artırma/azaltma yerine zorunlu belge, ISBT 128 DIN
  /// barkodu ve gerekçe doğrulaması yapar; silinemez denetim izi kaydı ekler.
  HospitalStockMovementLog recordStockMovement({
    required String bloodGroup,
    required StockMovementType type,
    required int units,
    required String doctorName,
    required String dinBarcode,
    StockInboundSource? inboundSource,
    DateTime? expiryDate,
    StockOutboundReason? outboundReason,
    String? patientProtocolNo,
    String? targetHospital,
    String? disposalNote,
  }) {
    if (units <= 0) {
      throw ArgumentError('Ünite sayısı en az 1 olmalıdır.');
    }

    final cleanDin = dinBarcode.trim().toUpperCase();
    if (cleanDin.isEmpty) {
      throw ArgumentError('ISBT 128 DIN Barkod No zorunludur.');
    }

    final currentStock =
        state.stocks.where((s) => s.bloodGroup == bloodGroup).firstOrNull;
    if (currentStock == null) {
      throw ArgumentError('Geçersiz kan grubu: $bloodGroup');
    }

    late final String justification;
    if (type == StockMovementType.inbound) {
      if (inboundSource == null) {
        throw ArgumentError('Stok girişi için kaynak seçimi zorunludur.');
      }
      if (expiryDate == null) {
        throw ArgumentError('Stok girişi için Son Kullanma Tarihi zorunludur.');
      }
      final sktText =
          '${expiryDate.day.toString().padLeft(2, '0')}.${expiryDate.month.toString().padLeft(2, '0')}.${expiryDate.year}';
      justification = '${inboundSource.label} • SKT: $sktText';
    } else {
      if (units > currentStock.availableUnits) {
        throw ArgumentError(
          'Yetersiz stok: $bloodGroup grubunda mevcut ${currentStock.availableUnits} ünite var.',
        );
      }
      if (outboundReason == null) {
        throw ArgumentError('Stok çıkışı için gerekçe seçimi zorunludur.');
      }
      switch (outboundReason) {
        case StockOutboundReason.patientTransfusion:
          final protocol = (patientProtocolNo ?? '').trim().toUpperCase();
          if (protocol.isEmpty) {
            throw ArgumentError(
              'Hasta Transfüzyonu için Hasta Protokol No zorunludur.',
            );
          }
          justification = '${outboundReason.label} • Protokol No: $protocol';
        case StockOutboundReason.interInstitutionalTransfer:
          final hospital = (targetHospital ?? '').trim();
          if (hospital.isEmpty) {
            throw ArgumentError(
              'Kurumlar Arası Transfer için Hedef Hastane seçimi zorunludur.',
            );
          }
          justification = '${outboundReason.label} • Hedef: $hospital';
        case StockOutboundReason.expiredDisposal:
          final note = (disposalNote ?? '').trim();
          if (note.isEmpty) {
            throw ArgumentError(
              'Miadı Dolmuş Fire/İmha için İmha Tutanak Notu zorunludur.',
            );
          }
          justification = '${outboundReason.label} • Tutanak: $note';
      }
    }

    final now = DateTime.now();
    final delta = type == StockMovementType.inbound ? units : -units;
    final entry = HospitalStockMovementLog(
      id: 'mov-${now.microsecondsSinceEpoch}',
      timestamp: now,
      doctorName:
          doctorName.trim().isEmpty ? 'Dr. Yetkili Hekim' : doctorName.trim(),
      bloodGroup: bloodGroup,
      type: type,
      units: units,
      dinBarcode: cleanDin,
      justification: justification,
      expiryDate: expiryDate,
      inboundSource: inboundSource,
      outboundReason: outboundReason,
      patientProtocolNo: patientProtocolNo?.trim().toUpperCase(),
      targetHospital: targetHospital?.trim(),
      disposalNote: disposalNote?.trim(),
    );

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
      stockMovements: [entry, ...state.stockMovements],
    );
    return entry;
  }

  /// 5070 Sayılı Kanun kapsamında hekim e-İmza damgası uygular.
  ElectronicSignatureStamp applyElectronicSignature(
    String orderId, {
    required String doctorName,
    CrossMatchStatus? newStatus,
  }) {
    final now = DateTime.now();
    final serial =
        'TR-NES-${now.year}-${(now.millisecondsSinceEpoch % 899999) + 100000}';
    final stamp = ElectronicSignatureStamp(
      signerName: doctorName.trim().isEmpty ? 'Dr. Yetkili Hekim' : doctorName,
      signedAt: now,
      certificateSerial: serial,
      lawReference: '5070 Sayılı Kanun Kapsamında e-İmza ile Onaylandı (Simülasyon)',
    );

    if (newStatus != null) {
      updateCrossMatchStatus(orderId, newStatus);
    }

    state = state.copyWith(
      orders: [
        for (final o in state.orders)
          if (o.id == orderId) o.copyWith(eSignature: stamp) else o,
      ],
    );
    return stamp;
  }

  /// Hasta başı çift barkod doğrulaması başarılı olduğunda istemi işaretler.
  void markBedsideVerified(String orderId, {DateTime? now}) {
    final verifiedAt = now ?? DateTime.now();
    state = state.copyWith(
      orders: [
        for (final o in state.orders)
          if (o.id == orderId)
            o.copyWith(bedsideVerified: true, bedsideVerifiedAt: verifiedAt)
          else
            o,
      ],
    );
  }

  /// Transfüzyonu başlatır (yalnızca Hazır + Hasta Başı Doğrulandı + e-İmzalı istemlerde).
  bool startTransfusion(String orderId, {DateTime? now}) {
    final target = state.orders.where((o) => o.id == orderId).firstOrNull;
    if (target == null || !target.canStartTransfusion) return false;
    final startedAt = now ?? DateTime.now();
    state = state.copyWith(
      orders: [
        for (final o in state.orders)
          if (o.id == orderId)
            o.copyWith(
              transfusionStarted: true,
              transfusionStartedAt: startedAt,
            )
          else
            o,
      ],
    );
    return true;
  }

  /// İstem için bildirilen hemovijilans reaksiyonunu hastanın geçmiş reaksiyonlarına ekler.
  void recordOrderReaction(String orderId, String reactionLabel) {
    final clean = reactionLabel.trim();
    if (clean.isEmpty) return;
    state = state.copyWith(
      orders: [
        for (final o in state.orders)
          if (o.id == orderId)
            o.copyWith(pastReactions: [clean, ...o.pastReactions])
          else
            o,
      ],
    );
  }

  /// Fire riski taşıyan bir ünite için acil transfer / takas teklifi oluşturur.
  void proposeFefoTransfer(String unitId) {
    state = state.copyWith(
      fefoInventory: [
        for (final u in state.fefoInventory)
          if (u.id == unitId) u.copyWith(transferProposed: true) else u,
      ],
    );
  }
}

final hospitalPortalProvider =
    StateNotifierProvider<HospitalPortalNotifier, HospitalPortalState>((ref) {
  return HospitalPortalNotifier();
});
