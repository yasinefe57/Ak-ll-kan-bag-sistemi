import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/tr_provinces.dart';
import '../models/ministry_models.dart';

class MinistryCommandState {
  const MinistryCommandState({
    required this.provinces,
    required this.bloodBuses,
    this.intercityTransfers = const [],
    this.dispatchRecommendations = const [],
    this.activeColdChainShipments = const [],
    this.activeDisasterMobilization,
    this.lastAlertMessage,
  });

  final List<ProvinceStockStatus> provinces;
  final List<BloodBusUnit> bloodBuses;
  final List<IntercityTransferRequest> intercityTransfers;
  final List<RegionalDispatchRecommendation> dispatchRecommendations;
  final List<ActiveColdChainShipment> activeColdChainShipments;
  final DisasterMobilizationRecord? activeDisasterMobilization;
  final String? lastAlertMessage;

  int get criticalProvinceCount =>
      provinces.where((p) => p.isCritical).length;

  int get pendingTransferCount => intercityTransfers
      .where((t) => t.status == IntercityTransferStatus.pending)
      .length;

  int get activeBusCount => bloodBuses.where((b) => b.isActive).length;

  int get totalDailyDonations =>
      provinces.fold<int>(0, (sum, p) => sum + p.dailyDonations);

  int get nationalAverageFill {
    if (provinces.isEmpty) return 0;
    final total = provinces.fold<int>(0, (sum, p) => sum + p.fillPercent);
    return (total / provinces.length).round();
  }

  MinistryCommandState copyWith({
    List<ProvinceStockStatus>? provinces,
    List<BloodBusUnit>? bloodBuses,
    List<IntercityTransferRequest>? intercityTransfers,
    List<RegionalDispatchRecommendation>? dispatchRecommendations,
    List<ActiveColdChainShipment>? activeColdChainShipments,
    DisasterMobilizationRecord? activeDisasterMobilization,
    bool clearDisasterMobilization = false,
    String? lastAlertMessage,
  }) {
    return MinistryCommandState(
      provinces: provinces ?? this.provinces,
      bloodBuses: bloodBuses ?? this.bloodBuses,
      intercityTransfers: intercityTransfers ?? this.intercityTransfers,
      dispatchRecommendations:
          dispatchRecommendations ?? this.dispatchRecommendations,
      activeColdChainShipments:
          activeColdChainShipments ?? this.activeColdChainShipments,
      activeDisasterMobilization: clearDisasterMobilization
          ? null
          : (activeDisasterMobilization ?? this.activeDisasterMobilization),
      lastAlertMessage: lastAlertMessage ?? this.lastAlertMessage,
    );
  }
}

List<ProvinceStockStatus> _buildAll81ProvinceStocks() {
  return [
    for (final meta in getAllProvinceMetas())
      ProvinceStockStatus(
        provinceName: meta.name,
        region: meta.region,
        location: meta.location,
        fillPercent: meta.fillPercent,
        criticalGroups: meta.criticalGroups,
        dailyDonations: meta.dailyDonations,
        activeHospitals: meta.activeHospitals,
      ),
  ];
}

class MinistryCommandNotifier extends StateNotifier<MinistryCommandState> {
  MinistryCommandNotifier()
      : super(
          MinistryCommandState(
            provinces: _buildAll81ProvinceStocks(),
            bloodBuses: const [
              BloodBusUnit(
                id: 'bus-34-01',
                plateCode: '34 KZL 018',
                city: 'İstanbul',
                district: 'Kadıköy Meydanı',
                routeNote: '09:00–18:00 Yoğun Bağış Noktası',
                occupancyPercent: 82,
                isActive: true,
                location: LatLng(40.9909, 29.0293),
              ),
              BloodBusUnit(
                id: 'bus-34-02',
                plateCode: '34 KZL 042',
                city: 'İstanbul',
                district: 'Beşiktaş İskele',
                routeNote: '10:00–19:00 Üniversite Kampüs Rotası',
                occupancyPercent: 64,
                isActive: true,
                location: LatLng(41.0422, 29.0067),
              ),
              BloodBusUnit(
                id: 'bus-06-01',
                plateCode: '06 KZL 105',
                city: 'Ankara',
                district: 'Kızılay Güvenpark',
                routeNote: '08:30–17:30 Merkez Koordinasyon',
                occupancyPercent: 71,
                isActive: true,
                location: LatLng(39.9208, 32.8541),
              ),
              BloodBusUnit(
                id: 'bus-35-01',
                plateCode: '35 KZL 077',
                city: 'İzmir',
                district: 'Konak Meydanı',
                routeNote: 'Bakım / Lojistik Hazırlık',
                occupancyPercent: 15,
                isActive: false,
                location: LatLng(38.4189, 27.1287),
              ),
            ],
            intercityTransfers: [
              IntercityTransferRequest(
                id: 'TRF-2026-401',
                fromProvince: 'Ankara',
                toProvince: 'İstanbul',
                bloodGroup: '0-',
                componentType: 'Eritrosit',
                units: 12,
                priority: 'Kritik',
                status: IntercityTransferStatus.pending,
              ),
              IntercityTransferRequest(
                id: 'TRF-2026-402',
                fromProvince: 'Konya',
                toProvince: 'İzmir',
                bloodGroup: 'AB-',
                componentType: 'Trombosit',
                units: 6,
                priority: 'Acil',
                status: IntercityTransferStatus.pending,
              ),
              IntercityTransferRequest(
                id: 'TRF-2026-403',
                fromProvince: 'Antalya',
                toProvince: 'Adana',
                bloodGroup: 'A-',
                componentType: 'TDP',
                units: 8,
                priority: 'Yüksek',
                status: IntercityTransferStatus.pending,
              ),
            ],
            dispatchRecommendations: const [
              RegionalDispatchRecommendation(
                id: 'rec-marmara',
                region: 'Marmara',
                fromProvince: 'Bursa',
                fromFillPercent: 78,
                toProvince: 'İstanbul',
                toFillPercent: 24,
                bloodGroup: '0-',
                units: 18,
                componentType: 'Eritrosit',
                estimatedEta: '1 sa 55 dk',
              ),
              RegionalDispatchRecommendation(
                id: 'rec-ege',
                region: 'Ege',
                fromProvince: 'Denizli',
                fromFillPercent: 76,
                toProvince: 'İzmir',
                toFillPercent: 28,
                bloodGroup: 'A-',
                units: 14,
                componentType: 'Eritrosit',
                estimatedEta: '2 sa 15 dk',
              ),
              RegionalDispatchRecommendation(
                id: 'rec-akdeniz',
                region: 'Akdeniz',
                fromProvince: 'Antalya',
                fromFillPercent: 81,
                toProvince: 'Adana',
                toFillPercent: 31,
                bloodGroup: 'AB-',
                units: 10,
                componentType: 'Trombosit',
                estimatedEta: '4 sa 10 dk',
              ),
              RegionalDispatchRecommendation(
                id: 'rec-icanadolu',
                region: 'İç Anadolu',
                fromProvince: 'Konya',
                fromFillPercent: 84,
                toProvince: 'Ankara',
                toFillPercent: 33,
                bloodGroup: '0-',
                units: 16,
                componentType: 'Eritrosit',
                estimatedEta: '2 sa 30 dk',
              ),
              RegionalDispatchRecommendation(
                id: 'rec-karadeniz',
                region: 'Karadeniz',
                fromProvince: 'Samsun',
                fromFillPercent: 79,
                toProvince: 'Trabzon',
                toFillPercent: 32,
                bloodGroup: 'B-',
                units: 12,
                componentType: 'Eritrosit',
                estimatedEta: '3 sa 05 dk',
              ),
              RegionalDispatchRecommendation(
                id: 'rec-doguanadolu',
                region: 'Doğu Anadolu',
                fromProvince: 'Malatya',
                fromFillPercent: 74,
                toProvince: 'Erzurum',
                toFillPercent: 26,
                bloodGroup: '0+',
                units: 15,
                componentType: 'Eritrosit',
                estimatedEta: '3 sa 45 dk',
              ),
              RegionalDispatchRecommendation(
                id: 'rec-guneydogu',
                region: 'Güneydoğu Anadolu',
                fromProvince: 'Kayseri',
                fromFillPercent: 77,
                toProvince: 'Gaziantep',
                toFillPercent: 25,
                bloodGroup: '0-',
                units: 14,
                componentType: 'TDP',
                estimatedEta: '2 sa 50 dk',
              ),
            ],
            activeColdChainShipments: const [
              ActiveColdChainShipment(
                id: 'SHP-2026-901',
                fromProvince: 'Ankara',
                toProvince: 'İstanbul',
                bloodGroup: '0-',
                units: 16,
                componentType: 'Eritrosit',
                temperatureC: 4.1,
                etaText: '1 sa 25 dk',
                carrierLabel: 'Kızılay Soğuk Zincir Kurye',
              ),
              ActiveColdChainShipment(
                id: 'SHP-2026-902',
                fromProvince: 'Konya',
                toProvince: 'İzmir',
                bloodGroup: 'A-',
                units: 10,
                componentType: 'Trombosit',
                temperatureC: 3.6,
                etaText: '2 sa 10 dk',
                carrierLabel: 'Bölge Lojistik Aracı',
              ),
              ActiveColdChainShipment(
                id: 'SHP-2026-903',
                fromProvince: 'Antalya',
                toProvince: 'Adana',
                bloodGroup: 'B-',
                units: 8,
                componentType: 'Eritrosit',
                temperatureC: 6.4,
                etaText: '48 dk',
                carrierLabel: 'Acil Soğuk Zincir Nakil',
              ),
              ActiveColdChainShipment(
                id: 'SHP-2026-904',
                fromProvince: 'Samsun',
                toProvince: 'Erzurum',
                bloodGroup: '0+',
                units: 12,
                componentType: 'Eritrosit',
                temperatureC: 4.3,
                etaText: '1 sa 50 dk',
                carrierLabel: 'Hava Ambulansı Destekli',
              ),
            ],
          ),
        );

  void toggleBusActive(String busId) {
    state = state.copyWith(
      bloodBuses: [
        for (final bus in state.bloodBuses)
          if (bus.id == busId) bus.copyWith(isActive: !bus.isActive) else bus,
      ],
    );
  }

  void updateBusRoute({
    required String busId,
    required String district,
    required String routeNote,
    required int occupancyPercent,
  }) {
    state = state.copyWith(
      bloodBuses: [
        for (final bus in state.bloodBuses)
          if (bus.id == busId)
            bus.copyWith(
              district: district.trim(),
              routeNote: routeNote.trim(),
              occupancyPercent: occupancyPercent.clamp(0, 100),
              isActive: true,
            )
          else
            bus,
      ],
    );
  }

  void sendRegionalAlert(String provinceName, {String? bloodGroup}) {
    final groupNote =
        (bloodGroup != null && bloodGroup.trim().isNotEmpty) ? ' ($bloodGroup)' : '';
    state = state.copyWith(
      lastAlertMessage:
          '$provinceName ili$groupNote için bölge kan merkezlerine ve uyumlu donörlere kritik eşik çağrısı iletildi.',
    );
  }

  void updateTransferStatus(
    String transferId,
    IntercityTransferStatus newStatus,
  ) {
    state = state.copyWith(
      intercityTransfers: [
        for (final t in state.intercityTransfers)
          if (t.id == transferId) t.copyWith(status: newStatus) else t,
      ],
    );
  }

  /// Belirli hedef il için stoğu yeterli ve mesafesi en yakın kaynak illeri önerir.
  List<TransferSourceCandidate> suggestTransferSources({
    required String targetProvince,
    required int unitsNeeded,
    int limit = 3,
  }) {
    final targetMeta = getProvinceMeta(targetProvince);
    const distanceCalc = Distance();

    final candidates = <TransferSourceCandidate>[];
    for (final p in state.provinces) {
      if (normalizeTurkishSearch(p.provinceName) ==
          normalizeTurkishSearch(targetProvince)) {
        continue;
      }
      if (p.availableUnits < unitsNeeded) continue;
      final km = distanceCalc
          .as(LengthUnit.Kilometer, targetMeta.location, p.location)
          .round()
          .clamp(35, 1650);
      candidates.add(
        TransferSourceCandidate(
          provinceName: p.provinceName,
          bkmName: '${p.provinceName} BKM',
          availableUnits: p.availableUnits,
          distanceKm: km,
          fillPercent: p.fillPercent,
        ),
      );
    }

    // Yeterli stok (>= 25 ünite veya doluluk >= %50) öncelikli, mesafeye göre en yakınlar
    candidates.sort((a, b) {
      final aSufficient = a.fillPercent >= 45 && a.availableUnits >= unitsNeeded + 8;
      final bSufficient = b.fillPercent >= 45 && b.availableUnits >= unitsNeeded + 8;
      if (aSufficient != bSufficient) return aSufficient ? -1 : 1;
      return a.distanceKm.compareTo(b.distanceKm);
    });

    return candidates.take(limit).toList();
  }

  /// Seçilen herhangi bir il için TransferSourceCandidate oluşturur.
  TransferSourceCandidate buildTransferSourceCandidate({
    required String sourceProvince,
    required String targetProvince,
  }) {
    final targetMeta = getProvinceMeta(targetProvince);
    const distanceCalc = Distance();
    final prov = state.provinces.firstWhere(
      (p) =>
          normalizeTurkishSearch(p.provinceName) ==
          normalizeTurkishSearch(sourceProvince),
      orElse: () {
        final meta = getProvinceMeta(sourceProvince);
        return ProvinceStockStatus(
          provinceName: meta.name,
          region: meta.region,
          location: meta.location,
          fillPercent: meta.fillPercent,
          criticalGroups: meta.criticalGroups,
          dailyDonations: meta.dailyDonations,
          activeHospitals: meta.activeHospitals,
        );
      },
    );
    final km = distanceCalc
        .as(LengthUnit.Kilometer, targetMeta.location, prov.location)
        .round()
        .clamp(35, 1650);
    return TransferSourceCandidate(
      provinceName: prov.provinceName,
      bkmName: '${prov.provinceName} BKM',
      availableUnits: prov.availableUnits,
      distanceKm: km,
      fillPercent: prov.fillPercent,
    );
  }

  /// Acil talep kartından veya komuta merkezinden şehirlerarası stok transferi başlatır.
  /// Kaynak ilin mevcut stoğundan transfer edilen üniteyi canlı olarak düşer.
  IntercityTransferRequest startIntercityTransfer({
    required String fromProvince,
    required String toProvince,
    required String bloodGroup,
    required int units,
    String componentType = 'Eritrosit',
    String priority = 'Kritik',
    TransferTransportMode transportMode = TransferTransportMode.coldChainRoad,
    String? estimatedEta,
  }) {
    final now = DateTime.now();
    final id = 'TRF-${now.year}-${(now.millisecondsSinceEpoch % 899) + 100}';
    final transfer = IntercityTransferRequest(
      id: id,
      fromProvince: fromProvince,
      toProvince: toProvince,
      bloodGroup: bloodGroup,
      componentType: componentType,
      units: units,
      priority: priority,
      status: IntercityTransferStatus.approved,
    );

    final updatedProvinces = state.provinces.map((p) {
      if (normalizeTurkishSearch(p.provinceName) ==
          normalizeTurkishSearch(fromProvince)) {
        final nextUnits = (p.availableUnits - units).clamp(0, 9999);
        final dropPercent = (units * 1.2).round().clamp(1, 25);
        final nextFill = (p.fillPercent - dropPercent).clamp(10, 100);
        return p.copyWith(
          availableUnits: nextUnits,
          fillPercent: nextFill,
        );
      }
      return p;
    }).toList();

    final etaLabel = estimatedEta ??
        buildTransferSourceCandidate(
          sourceProvince: fromProvince,
          targetProvince: toProvince,
        ).formattedEta(transportMode);

    final newShipment = ActiveColdChainShipment(
      id: 'SHP-${now.year}-${(now.millisecondsSinceEpoch % 899) + 100}',
      fromProvince: fromProvince,
      toProvince: toProvince,
      bloodGroup: bloodGroup,
      units: units,
      componentType: componentType,
      temperatureC: 3.9,
      etaText: etaLabel,
      carrierLabel: transportMode.label,
    );

    state = state.copyWith(
      provinces: updatedProvinces,
      intercityTransfers: [transfer, ...state.intercityTransfers],
      activeColdChainShipments: [newShipment, ...state.activeColdChainShipments],
      lastAlertMessage:
          '$id: $fromProvince BKM → $toProvince ($bloodGroup, $units Ünite $componentType • ${transportMode.label} • Tahmini Varış: $etaLabel) transferi başlatıldı.',
    );
    return transfer;
  }

  /// 7 bölge acil sevkiyat önerisinden tek tıkla sevkiyat emri verir ve
  /// Aktif Soğuk Zincir Sevkiyatları listesine anlık ekler.
  ActiveColdChainShipment? dispatchRegionalRecommendation(
    String recommendationId,
  ) {
    final rec = state.dispatchRecommendations
        .where((r) => r.id == recommendationId)
        .firstOrNull;
    if (rec == null || rec.dispatched) return null;

    final now = DateTime.now();
    final shipment = ActiveColdChainShipment(
      id: 'SHP-${now.year}-${(now.millisecondsSinceEpoch % 899) + 100}',
      fromProvince: rec.fromProvince,
      toProvince: rec.toProvince,
      bloodGroup: rec.bloodGroup,
      units: rec.units,
      componentType: rec.componentType,
      temperatureC: 3.9,
      etaText: rec.estimatedEta,
      carrierLabel: 'Ulusal Kriz Masası Sevkiyatı (${rec.region})',
    );

    state = state.copyWith(
      dispatchRecommendations: [
        for (final r in state.dispatchRecommendations)
          if (r.id == recommendationId) r.copyWith(dispatched: true) else r,
      ],
      activeColdChainShipments: [shipment, ...state.activeColdChainShipments],
      lastAlertMessage:
          'Sevkiyat Emri Verildi (${shipment.id}): ${rec.fromProvince} → ${rec.toProvince} (${rec.bloodGroup}, ${rec.units} Ünite ${rec.componentType}).',
    );
    return shipment;
  }

  static const Map<String, List<String>> _neighborProvinceMap = {
    'İstanbul': ['Kocaeli', 'Bursa', 'Tekirdağ'],
    'Ankara': ['Konya', 'Eskişehir', 'Kayseri'],
    'İzmir': ['Manisa', 'Aydın', 'Balıkesir'],
    'Hatay': ['Adana', 'Gaziantep', 'Mersin'],
    'Kahramanmaraş': ['Gaziantep', 'Kayseri', 'Adana'],
    'Adana': ['Mersin', 'Antalya', 'Kayseri'],
    'Gaziantep': ['Şanlıurfa', 'Adana', 'Kayseri'],
    'Erzurum': ['Trabzon', 'Malatya', 'Sivas'],
    'Van': ['Diyarbakır', 'Erzurum', 'Malatya'],
    'Bursa': ['Kocaeli', 'Eskişehir', 'Balıkesir'],
    'Antalya': ['Mersin', 'Konya', 'Denizli'],
    'Diyarbakır': ['Şanlıurfa', 'Malatya', 'Gaziantep'],
  };

  List<String> _resolveNeighborProvinces(String provinceName) {
    final mapped = _neighborProvinceMap[provinceName];
    if (mapped != null) return mapped;

    final target =
        state.provinces.where((p) => p.provinceName == provinceName).firstOrNull;
    final sameRegion = state.provinces
        .where(
          (p) =>
              p.provinceName != provinceName &&
              (target == null || p.region == target.region),
        )
        .toList()
      ..sort((a, b) => b.fillPercent.compareTo(a.fillPercent));

    final picked = sameRegion.take(2).map((p) => p.provinceName).toList();
    if (picked.length < 2) {
      for (final fallback in const ['Ankara', 'Konya', 'İstanbul']) {
        if (fallback != provinceName && !picked.contains(fallback)) {
          picked.add(fallback);
        }
        if (picked.length == 2) break;
      }
    }
    return picked;
  }

  /// Afet / Kırmızı Alarm Modu (Simülasyon): seçili il için toplu acil çağrı ve
  /// komşu illerden otomatik kan mobilizasyonu başlatır.
  DisasterMobilizationRecord triggerDisasterRedAlertMobilization(
    String provinceName,
  ) {
    final neighbors = _resolveNeighborProvinces(provinceName);
    final now = DateTime.now();
    final newShipments = <ActiveColdChainShipment>[];
    var totalUnits = 0;

    for (var i = 0; i < neighbors.length; i++) {
      final fromProv = neighbors[i];
      final units = 14 + (i * 4);
      totalUnits += units;
      newShipments.add(
        ActiveColdChainShipment(
          id: 'AFET-${(now.millisecondsSinceEpoch % 899) + 100 + i}',
          fromProvince: fromProv,
          toProvince: provinceName,
          bloodGroup: i == 0 ? '0-' : (i == 1 ? '0+' : 'A-'),
          units: units,
          componentType: 'Eritrosit (Afet Paketi)',
          temperatureC: 3.8 + (i * 0.2),
          etaText: '${45 + (i * 25)} dk',
          carrierLabel: 'AFAD & Kızılay Kırmızı Alarm Konvoyu',
          isDisasterMobilization: true,
        ),
      );
    }

    final record = DisasterMobilizationRecord(
      targetProvince: provinceName,
      mobilizedProvinces: neighbors,
      totalMobilizedUnits: totalUnits,
      triggeredAt: now,
    );

    state = state.copyWith(
      activeColdChainShipments: [
        ...newShipments,
        ...state.activeColdChainShipments,
      ],
      activeDisasterMobilization: record,
      lastAlertMessage:
          'AFET / KIRMIZI ALARM ($provinceName): Toplu acil bağış çağrısı açıldı; komşu illerden (${neighbors.join(", ")}) toplam $totalUnits ünite kan mobilizasyonu başlatıldı.',
    );
    return record;
  }

  void clearDisasterRedAlertMobilization() {
    state = state.copyWith(
      clearDisasterMobilization: true,
      lastAlertMessage: 'Afet / Kırmızı Alarm simülasyonu sonlandırıldı.',
    );
  }
}

final ministryCommandProvider =
    StateNotifierProvider<MinistryCommandNotifier, MinistryCommandState>((ref) {
  return MinistryCommandNotifier();
});
