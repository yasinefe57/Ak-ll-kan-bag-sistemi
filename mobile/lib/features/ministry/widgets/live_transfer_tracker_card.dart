import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../models/logistics_models.dart';
import '../providers/system_health_provider.dart';

/// Canlı Acil Transfer Takibi (Harita rota çizgisi, ETA & Kutu İçi Sıcaklık).
class LiveTransferTrackerCard extends ConsumerWidget {
  const LiveTransferTrackerCard({
    super.key,
    this.compact = false,
  });

  final bool compact;

  static const List<LiveBloodTransfer> activeTransfers = [
    LiveBloodTransfer(
      id: 'trf-1',
      vehicleType: TransferVehicleType.ambulance,
      fromCenter: 'Kızılay Marmara BKM',
      toCenter: 'İstanbul Şehir Hast.',
      fromLocation: LatLng(41.015, 28.955),
      toLocation: LatLng(41.108, 28.885),
      progressPercent: 68,
      etaMinutes: 11,
      boxTempC: 3.6,
      bloodGroup: '0-',
      units: 6,
    ),
    LiveBloodTransfer(
      id: 'trf-2',
      vehicleType: TransferVehicleType.emergencyDrone,
      fromCenter: 'Ankara Bölge Merkezi',
      toCenter: 'Bilkent Şehir Hast.',
      fromLocation: LatLng(39.942, 32.854),
      toLocation: LatLng(39.905, 32.752),
      progressPercent: 45,
      etaMinutes: 7,
      boxTempC: 4.1,
      bloodGroup: 'A-',
      units: 4,
    ),
    LiveBloodTransfer(
      id: 'trf-3',
      vehicleType: TransferVehicleType.coldChainCourier,
      fromCenter: 'İzmir Ege BKM',
      toCenter: 'Ege Ünv. Tıp Fak.',
      fromLocation: LatLng(38.423, 27.142),
      toLocation: LatLng(38.458, 27.218),
      progressPercent: 82,
      etaMinutes: 5,
      boxTempC: 3.2,
      bloodGroup: 'B-',
      units: 3,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = activeTransfers.first;
    final iotOutage = ref.watch(isIotColdChainOutageProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.route_outlined, color: AppTheme.primaryRed),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Canlı Acil Transfer Takibi (ETA & Soğuk Zincir)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                ),
              ],
            ),
            if (iotOutage) ...[
              const SizedBox(height: 8),
              Container(
                key: const Key('iot_outage_manual_coldchain_banner'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.primaryRed),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.sensors_off_outlined,
                      size: 18,
                      color: AppTheme.primaryRedDark,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'IoT sıcaklık verisi alınamıyor — Manuel soğuk zincir kontrolü gerekli',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryRedDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (!compact) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 155,
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: primary.currentLocation,
                      initialZoom: 10.5,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'tr.gov.saglik.akillikan',
                      ),
                      PolylineLayer(
                        polylines: [
                          for (final t in activeTransfers)
                            Polyline(
                              points: [t.fromLocation, t.toLocation],
                              strokeWidth: 3.5,
                              color: AppTheme.primaryRed,
                            ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          for (final t in activeTransfers)
                            Marker(
                              point: t.currentLocation,
                              width: 34,
                              height: 34,
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: AppTheme.primaryRed,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.local_shipping,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            for (final t in activeTransfers)
              Container(
                key: Key('live_transfer_${t.id}'),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9F6F8),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE6DDE2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${t.vehicleType.label}: ${t.fromCenter} → ${t.toCenter}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: iotOutage
                                ? const Color(0xFFFEF2F2)
                                : (t.isTempSafe
                                    ? const Color(0xFFECFDF5)
                                    : const Color(0xFFFEF2F2)),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            iotOutage
                                ? 'Manuel Kontrol'
                                : '+${t.boxTempC.toStringAsFixed(1)} °C',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: iotOutage
                                  ? AppTheme.primaryRedDark
                                  : (t.isTempSafe
                                      ? AppTheme.successGreen
                                      : AppTheme.primaryRedDark),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: t.progressPercent / 100.0,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(99),
                      color: AppTheme.primaryRed,
                      backgroundColor: const Color(0xFFE6DDE2),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${t.bloodGroup} (${t.units} Ünite) • İlerleme: %${t.progressPercent} • ETA: ${t.etaMinutes} dk',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
