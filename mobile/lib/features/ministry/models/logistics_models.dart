import 'package:latlong2/latlong.dart';

/// Acil kan transfer aracı türü.
enum TransferVehicleType {
  ambulance('Ambulans'),
  coldChainCourier('Soğuk Zincir Kurye'),
  emergencyDrone('Acil İHA / Drone');

  const TransferVehicleType(this.label);

  final String label;
}

/// Canlı acil kan transferi telemetri kaydı.
class LiveBloodTransfer {
  const LiveBloodTransfer({
    required this.id,
    required this.vehicleType,
    required this.fromCenter,
    required this.toCenter,
    required this.fromLocation,
    required this.toLocation,
    required this.progressPercent,
    required this.etaMinutes,
    required this.boxTempC,
    required this.bloodGroup,
    required this.units,
  });

  final String id;
  final TransferVehicleType vehicleType;
  final String fromCenter;
  final String toCenter;
  final LatLng fromLocation;
  final LatLng toLocation;
  final int progressPercent;
  final int etaMinutes;
  final double boxTempC;
  final String bloodGroup;
  final int units;

  bool get isTempSafe => boxTempC >= 2.0 && boxTempC <= 6.0;

  LatLng get currentLocation {
    final t = (progressPercent / 100.0).clamp(0.0, 1.0);
    return LatLng(
      fromLocation.latitude + (toLocation.latitude - fromLocation.latitude) * t,
      fromLocation.longitude +
          (toLocation.longitude - fromLocation.longitude) * t,
    );
  }
}

/// Bölge tarama laboratuvarı (NAT / ELISA) iş yükü modeli.
class RegionalLabStatus {
  const RegionalLabStatus({
    required this.id,
    required this.city,
    required this.labName,
    required this.loadPercent,
    required this.pendingSamples,
    required this.estimatedWaitMinutes,
  });

  final String id;
  final String city;
  final String labName;
  final int loadPercent;
  final int pendingSamples;
  final int estimatedWaitMinutes;

  bool get isBottleneck => loadPercent >= 85;

  RegionalLabStatus copyWith({
    int? loadPercent,
    int? pendingSamples,
    int? estimatedWaitMinutes,
  }) {
    return RegionalLabStatus(
      id: id,
      city: city,
      labName: labName,
      loadPercent: loadPercent ?? this.loadPercent,
      pendingSamples: pendingSamples ?? this.pendingSamples,
      estimatedWaitMinutes: estimatedWaitMinutes ?? this.estimatedWaitMinutes,
    );
  }
}
