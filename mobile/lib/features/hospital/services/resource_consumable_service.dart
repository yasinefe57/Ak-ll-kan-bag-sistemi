import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/resource_consumable_models.dart';

/// Faz V2-14: Kaynak, Bağış Koltuğu, Cihaz Kapasitesi ve Sarf Malzeme Yönetimi Servisi.
class ResourceConsumableNotifier extends StateNotifier<ResourceConsumableState> {
  ResourceConsumableNotifier(this._ref) : super(_initialState());

  final Ref _ref;

  static ResourceConsumableState _initialState() {
    return const ResourceConsumableState(
      chairSummaries: [
        DonationChairSummary(
          centerId: 'ctr-ank',
          centerName: 'Ankara Bölge Kan Merkezi',
          totalChairs: 24,
          activeChairs: 22,
          occupiedChairs: 18,
        ),
        DonationChairSummary(
          centerId: 'ctr-ist',
          centerName: 'İstanbul Çapa Kan Merkezi',
          totalChairs: 32,
          activeChairs: 30,
          occupiedChairs: 26,
        ),
        DonationChairSummary(
          centerId: 'ctr-izm',
          centerName: 'İzmir Ege Kan Merkezi',
          totalChairs: 18,
          activeChairs: 16,
          occupiedChairs: 11,
        ),
      ],
      equipments: [
        OperationalEquipment(
          id: 'eq-aph-01',
          name: 'Aferez Cihazı AF-101',
          equipmentType: 'Aferez Cihazı',
          centerName: 'Ankara Bölge Kan Merkezi',
          status: EquipmentStatus.active,
          utilizationPercent: 84,
          lastMaintenanceLabel: '12 gün önce',
        ),
        OperationalEquipment(
          id: 'eq-aph-02',
          name: 'Aferez Cihazı AF-204',
          equipmentType: 'Aferez Cihazı',
          centerName: 'İstanbul Çapa Kan Merkezi',
          status: EquipmentStatus.maintenance,
          utilizationPercent: 0,
          lastMaintenanceLabel: 'Bakım Devam Ediyor',
        ),
        OperationalEquipment(
          id: 'eq-cnt-01',
          name: 'Soğutmalı Santrifüj SN-09',
          equipmentType: 'Santrifüj',
          centerName: 'Ankara Bölge Kan Merkezi',
          status: EquipmentStatus.active,
          utilizationPercent: 78,
          lastMaintenanceLabel: '5 gün önce',
        ),
        OperationalEquipment(
          id: 'eq-cnt-02',
          name: 'Soğutmalı Santrifüj SN-14',
          equipmentType: 'Santrifüj',
          centerName: 'İzmir Ege Kan Merkezi',
          status: EquipmentStatus.faulty,
          utilizationPercent: 0,
          lastMaintenanceLabel: 'Teknik Servis Bekliyor',
        ),
      ],
      consumables: [
        ConsumableStockItem(
          id: 'con-nat-01',
          name: 'NAT/ELISA HIV-HCV-HBV Test Kiti',
          category: ConsumableCategory.natElisaKit,
          centerName: 'Ankara Bölge Kan Merkezi',
          currentStock: 42,
          criticalThreshold: 100,
          maxCapacity: 400,
          dailyBurnRate: 28,
          unit: 'Kit',
        ),
        ConsumableStockItem(
          id: 'con-bag-01',
          name: 'Üçlü Boş Kan Torbası (450 mL CPDA-1)',
          category: ConsumableCategory.bloodBag,
          centerName: 'İstanbul Çapa Kan Merkezi',
          currentStock: 65,
          criticalThreshold: 120,
          maxCapacity: 600,
          dailyBurnRate: 45,
          unit: 'Adet',
        ),
        ConsumableStockItem(
          id: 'con-aph-01',
          name: 'Tek Kullanımlık Aferez Trombosit Seti',
          category: ConsumableCategory.apheresisSet,
          centerName: 'Ankara Bölge Kan Merkezi',
          currentStock: 18,
          criticalThreshold: 30,
          maxCapacity: 150,
          dailyBurnRate: 9,
          unit: 'Set',
        ),
        ConsumableStockItem(
          id: 'con-rea-01',
          name: 'Anti-A / Anti-B / Anti-D Reaktif Seti',
          category: ConsumableCategory.reagent,
          centerName: 'İzmir Ege Kan Merkezi',
          currentStock: 210,
          criticalThreshold: 80,
          maxCapacity: 300,
          dailyBurnRate: 14,
          unit: 'Şişe',
        ),
      ],
      supplyOrders: [],
    );
  }

  /// Kritik eşik altı veya düşük stoklu sarf malzeme için tek tıkla Merkezi Tedarik Talebi oluşturur.
  CentralSupplyOrder? createCentralSupplyOrder({
    required String itemId,
    required String actorName,
    required String actorRole,
    int? customQuantity,
  }) {
    if (actorRole != 'hospital' && actorRole != 'ministry') {
      return null;
    }

    final idx = state.consumables.indexWhere((c) => c.id == itemId);
    if (idx == -1) return null;

    final item = state.consumables[idx];
    final orderQty = customQuantity ??
        (item.maxCapacity - item.currentStock).clamp(50, item.maxCapacity);
    final now = DateTime.now();
    final maskedActor = PrivacyMasker.maskName(actorName);

    final order = CentralSupplyOrder(
      id: 'sup-${now.microsecondsSinceEpoch}-${state.supplyOrders.length + 1}',
      itemId: item.id,
      itemName: item.name,
      category: item.category,
      centerName: item.centerName,
      requestedQuantity: orderQty,
      unit: item.unit,
      status: SupplyOrderStatus.pending,
      createdAt: now,
      requestedByMasked: maskedActor,
    );

    state = state.copyWith(
      supplyOrders: [order, ...state.supplyOrders],
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.centralSupplyRequested,
          actorName: actorName,
          actorRole: actorRole,
          targetId: order.id,
          detail:
              '${item.centerName} için ${item.name} ($orderQty ${item.unit}) merkezi tedarik talebi oluşturuldu.',
        );

    return order;
  }

  /// Tedarik talebi durumunu ilerletir: Beklemede -> Onaylandı -> Sevkiyatta.
  void advanceSupplyOrderStatus(
    String orderId, {
    required String actorName,
    required String actorRole,
  }) {
    if (actorRole != 'hospital' && actorRole != 'ministry') return;

    final updatedOrders = state.supplyOrders.map((order) {
      if (order.id != orderId) return order;
      final nextStatus = switch (order.status) {
        SupplyOrderStatus.pending => SupplyOrderStatus.approved,
        SupplyOrderStatus.approved => SupplyOrderStatus.inTransit,
        SupplyOrderStatus.inTransit => SupplyOrderStatus.inTransit,
      };
      return order.copyWith(status: nextStatus);
    }).toList();

    state = state.copyWith(supplyOrders: updatedOrders);

    final updated = updatedOrders.firstWhere(
      (o) => o.id == orderId,
      orElse: () => updatedOrders.first,
    );
    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.centralSupplyStatusUpdated,
          actorName: actorName,
          actorRole: actorRole,
          targetId: orderId,
          detail:
              '${updated.itemName} tedarik talebi "${updated.status.label}" aşamasına alındı.',
        );
  }

  /// Cihaz durumunu günceller.
  void updateEquipmentStatus(String equipmentId, EquipmentStatus newStatus) {
    final updated = state.equipments.map((e) {
      if (e.id != equipmentId) return e;
      return e.copyWith(
        status: newStatus,
        utilizationPercent: newStatus == EquipmentStatus.active ? 75 : 0,
      );
    }).toList();
    state = state.copyWith(equipments: updated);
  }
}

final resourceConsumableProvider = StateNotifierProvider<
    ResourceConsumableNotifier, ResourceConsumableState>((ref) {
  return ResourceConsumableNotifier(ref);
});
