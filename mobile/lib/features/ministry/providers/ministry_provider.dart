import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../models/ministry_models.dart';

class MinistryCommandState {
  const MinistryCommandState({
    required this.provinces,
    required this.bloodBuses,
    this.lastAlertMessage,
  });

  final List<ProvinceStockStatus> provinces;
  final List<BloodBusUnit> bloodBuses;
  final String? lastAlertMessage;

  int get criticalProvinceCount =>
      provinces.where((p) => p.isCritical).length;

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
    String? lastAlertMessage,
  }) {
    return MinistryCommandState(
      provinces: provinces ?? this.provinces,
      bloodBuses: bloodBuses ?? this.bloodBuses,
      lastAlertMessage: lastAlertMessage ?? this.lastAlertMessage,
    );
  }
}

class MinistryCommandNotifier extends StateNotifier<MinistryCommandState> {
  MinistryCommandNotifier()
      : super(
          const MinistryCommandState(
            provinces: [
              ProvinceStockStatus(
                provinceName: 'İstanbul',
                region: 'Marmara',
                location: LatLng(41.0082, 28.9784),
                fillPercent: 28,
                criticalGroups: ['0-', 'A-', 'B-'],
                dailyDonations: 1420,
                activeHospitals: 68,
              ),
              ProvinceStockStatus(
                provinceName: 'Ankara',
                region: 'İç Anadolu',
                location: LatLng(39.9334, 32.8597),
                fillPercent: 46,
                criticalGroups: ['0-'],
                dailyDonations: 690,
                activeHospitals: 34,
              ),
              ProvinceStockStatus(
                provinceName: 'İzmir',
                region: 'Ege',
                location: LatLng(38.4237, 27.1428),
                fillPercent: 31,
                criticalGroups: ['0-', 'AB-'],
                dailyDonations: 510,
                activeHospitals: 27,
              ),
              ProvinceStockStatus(
                provinceName: 'Adana',
                region: 'Akdeniz',
                location: LatLng(37.0000, 35.3213),
                fillPercent: 34,
                criticalGroups: ['A-', 'B-'],
                dailyDonations: 285,
                activeHospitals: 16,
              ),
              ProvinceStockStatus(
                provinceName: 'Bursa',
                region: 'Marmara',
                location: LatLng(40.1885, 29.0610),
                fillPercent: 54,
                criticalGroups: ['0-'],
                dailyDonations: 340,
                activeHospitals: 19,
              ),
              ProvinceStockStatus(
                provinceName: 'Antalya',
                region: 'Akdeniz',
                location: LatLng(36.8969, 30.7133),
                fillPercent: 62,
                criticalGroups: [],
                dailyDonations: 310,
                activeHospitals: 18,
              ),
              ProvinceStockStatus(
                provinceName: 'Konya',
                region: 'İç Anadolu',
                location: LatLng(37.8746, 32.4932),
                fillPercent: 71,
                criticalGroups: [],
                dailyDonations: 265,
                activeHospitals: 14,
              ),
              ProvinceStockStatus(
                provinceName: 'Trabzon',
                region: 'Karadeniz',
                location: LatLng(41.0027, 39.7168),
                fillPercent: 58,
                criticalGroups: ['AB-'],
                dailyDonations: 175,
                activeHospitals: 11,
              ),
            ],
            bloodBuses: [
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

  void sendRegionalAlert(String provinceName) {
    state = state.copyWith(
      lastAlertMessage:
          '$provinceName ili için bölge kan merkezlerine ve uyumlu donörlere kritik eşik çağrısı iletildi.',
    );
  }
}

final ministryCommandProvider =
    StateNotifierProvider<MinistryCommandNotifier, MinistryCommandState>((ref) {
  return MinistryCommandNotifier();
});
