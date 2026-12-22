/// Faz V2-14: Kaynak, Bağış Koltuğu, Cihaz Kapasitesi ve Kritik Sarf Malzeme Modelleri.

enum EquipmentStatus {
  active('Aktif'),
  maintenance('Bakımda'),
  faulty('Arızalı');

  const EquipmentStatus(this.label);
  final String label;
}

enum ConsumableCategory {
  bloodBag('Boş Kan Torbası'),
  natElisaKit('NAT/ELISA Test Kiti'),
  apheresisSet('Aferez Seti'),
  reagent('Reaktif & Çözelti');

  const ConsumableCategory(this.label);
  final String label;
}

enum SupplyOrderStatus {
  pending('Beklemede'),
  approved('Onaylandı'),
  inTransit('Sevkiyatta');

  const SupplyOrderStatus(this.label);
  final String label;
}

class DonationChairSummary {
  const DonationChairSummary({
    required this.centerId,
    required this.centerName,
    required this.totalChairs,
    required this.activeChairs,
    required this.occupiedChairs,
  });

  final String centerId;
  final String centerName;
  final int totalChairs;
  final int activeChairs;
  final int occupiedChairs;

  int get occupancyPercent =>
      activeChairs == 0 ? 0 : ((occupiedChairs / activeChairs) * 100).round();
}

class OperationalEquipment {
  const OperationalEquipment({
    required this.id,
    required this.name,
    required this.equipmentType,
    required this.centerName,
    required this.status,
    required this.utilizationPercent,
    required this.lastMaintenanceLabel,
  });

  final String id;
  final String name;
  final String equipmentType;
  final String centerName;
  final EquipmentStatus status;
  final int utilizationPercent;
  final String lastMaintenanceLabel;

  OperationalEquipment copyWith({
    EquipmentStatus? status,
    int? utilizationPercent,
  }) {
    return OperationalEquipment(
      id: id,
      name: name,
      equipmentType: equipmentType,
      centerName: centerName,
      status: status ?? this.status,
      utilizationPercent: utilizationPercent ?? this.utilizationPercent,
      lastMaintenanceLabel: lastMaintenanceLabel,
    );
  }
}

class ConsumableStockItem {
  const ConsumableStockItem({
    required this.id,
    required this.name,
    required this.category,
    required this.centerName,
    required this.currentStock,
    required this.criticalThreshold,
    required this.maxCapacity,
    required this.dailyBurnRate,
    required this.unit,
  });

  final String id;
  final String name;
  final ConsumableCategory category;
  final String centerName;
  final int currentStock;
  final int criticalThreshold;
  final int maxCapacity;
  final int dailyBurnRate;
  final String unit;

  bool get isCritical => currentStock <= criticalThreshold;

  int get estimatedDaysLeft =>
      dailyBurnRate <= 0 ? 99 : (currentStock / dailyBurnRate).floor();

  double get fillRatio =>
      maxCapacity <= 0 ? 0 : (currentStock / maxCapacity).clamp(0.0, 1.0);
}

class CentralSupplyOrder {
  const CentralSupplyOrder({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.category,
    required this.centerName,
    required this.requestedQuantity,
    required this.unit,
    required this.status,
    required this.createdAt,
    required this.requestedByMasked,
  });

  final String id;
  final String itemId;
  final String itemName;
  final ConsumableCategory category;
  final String centerName;
  final int requestedQuantity;
  final String unit;
  final SupplyOrderStatus status;
  final DateTime createdAt;
  final String requestedByMasked;

  CentralSupplyOrder copyWith({
    SupplyOrderStatus? status,
  }) {
    return CentralSupplyOrder(
      id: id,
      itemId: itemId,
      itemName: itemName,
      category: category,
      centerName: centerName,
      requestedQuantity: requestedQuantity,
      unit: unit,
      status: status ?? this.status,
      createdAt: createdAt,
      requestedByMasked: requestedByMasked,
    );
  }
}

class ResourceConsumableState {
  const ResourceConsumableState({
    required this.chairSummaries,
    required this.equipments,
    required this.consumables,
    required this.supplyOrders,
  });

  final List<DonationChairSummary> chairSummaries;
  final List<OperationalEquipment> equipments;
  final List<ConsumableStockItem> consumables;
  final List<CentralSupplyOrder> supplyOrders;

  int get totalActiveChairs =>
      chairSummaries.fold(0, (sum, c) => sum + c.activeChairs);

  int get totalOccupiedChairs =>
      chairSummaries.fold(0, (sum, c) => sum + c.occupiedChairs);

  int get overallChairOccupancyPercent => totalActiveChairs == 0
      ? 0
      : ((totalOccupiedChairs / totalActiveChairs) * 100).round();

  int get activeEquipmentCount =>
      equipments.where((e) => e.status == EquipmentStatus.active).length;

  int get criticalConsumableCount =>
      consumables.where((c) => c.isCritical).length;

  int get openSupplyOrderCount =>
      supplyOrders.where((o) => o.status != SupplyOrderStatus.inTransit).length;

  bool hasActiveOrderForItem(String itemId) =>
      supplyOrders.any((o) => o.itemId == itemId);

  ResourceConsumableState copyWith({
    List<DonationChairSummary>? chairSummaries,
    List<OperationalEquipment>? equipments,
    List<ConsumableStockItem>? consumables,
    List<CentralSupplyOrder>? supplyOrders,
  }) {
    return ResourceConsumableState(
      chairSummaries: chairSummaries ?? this.chairSummaries,
      equipments: equipments ?? this.equipments,
      consumables: consumables ?? this.consumables,
      supplyOrders: supplyOrders ?? this.supplyOrders,
    );
  }
}
